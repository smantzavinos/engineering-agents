"""Unit tests for superproject workspace routing of submodule repositories.

Covers pipeline-dispatch.py (repo_env, prompts, submodule-safe worktree cleanup),
gh-project.py (workspace PR normalization and repo_config), and board-sync.py
(cross-repo PR reference matching).

Requirement: FR-001
"""
import importlib.util
import os
import pathlib
import subprocess
import tempfile
import unittest

SCRIPTS = pathlib.Path(__file__).resolve().parents[2] / 'scripts'


def _load(name, filename):
    spec = importlib.util.spec_from_file_location(name, SCRIPTS / filename)
    if spec is None or spec.loader is None:
        raise ImportError(filename)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


pd = _load('pipeline_dispatch_ws', 'pipeline-dispatch.py')
gp = _load('gh_project_ws', 'gh-project.py')
bs = _load('board_sync_ws', 'board-sync.py')


def _git(cwd, *args):
    r = subprocess.run(['git', '-C', str(cwd), *args], capture_output=True, text=True, check=False)
    if r.returncode != 0:
        raise AssertionError(f'git {" ".join(args)} failed ({r.returncode}): {r.stderr or r.stdout}')
    return r.stdout


class RepoEnvWorkspace(unittest.TestCase):
    def test_workspace_repo_gets_superproject_checkout_and_namespaced_branch_and_worktree_root(self):
        repos = {
            'org/root': {'checkout': '/repos/root', 'base': 'main'},
            'org/sub': {'checkout': '/repos/sub', 'base': 'main', 'workspace': 'org/root', 'submodule_path': 'web/sub'},
        }
        board = [pathlib.Path('/state'), pathlib.Path('/state/repositories/org__sub')]
        root_env = pd.repo_env('org/root', repos['org/root'], 'org/root', board, repos=repos)
        sub_env = pd.repo_env('org/sub', repos['org/sub'], 'org/root', board, repos=repos)

        self.assertEqual(root_env['PIPELINE_REPO'], 'org/root')
        self.assertEqual(root_env['PIPELINE_CHECKOUT'], '/repos/root')
        self.assertNotIn('PIPELINE_WORK_CHECKOUT', root_env)
        self.assertNotIn('PIPELINE_WORK_REPO', root_env)

        self.assertEqual(sub_env['PIPELINE_REPO'], 'org/sub')
        self.assertEqual(sub_env['PIPELINE_CHECKOUT'], '/repos/sub')
        self.assertEqual(sub_env['PIPELINE_WORK_CHECKOUT'], '/repos/root')
        self.assertEqual(sub_env['PIPELINE_WORK_REPO'], 'org/root')
        self.assertEqual(sub_env['PIPELINE_WORK_BASE'], 'main')
        self.assertEqual(sub_env['PIPELINE_SUBMODULE_PATH'], 'web/sub')
        self.assertEqual(sub_env['PIPELINE_BRANCH_TEMPLATE'], 'item/web-sub/{n}')
        self.assertEqual(pd.worktree_root(sub_env), '/repos/root-worktrees/web-sub')
        self.assertNotEqual(pd.worktree_root(root_env), pd.worktree_root(sub_env))

    def test_prompt_templates_render_with_and_without_workspace(self):
        work_tpl = (SCRIPTS / 'pipeline-prompts' / 'work.md').read_text(encoding='utf-8')
        triage_tpl = (SCRIPTS / 'pipeline-prompts' / 'triage.md').read_text(encoding='utf-8')

        plain_work = work_tpl.format(
            repo='org/root', number=10, title='Fix thing', handle='/devbot', tag='work-1',
            result_file='/tmp/r.json', checkout='/repos/root', scripts_dir='/scripts',
            reason='start', track='standard-implementation', stage='Plan', autonomy='gated',
            worktree='/repos/root-worktrees/item-10', branch='item/10', plan_dir='',
            reply_verb='none', next_step='start', reply_body='',
            workspace_note=pd.workspace_prompt_note('work', 'org/root', 10, '', '', '/repos/root'),
        )
        self.assertNotIn('Superproject workspace', plain_work)

        ws_work = work_tpl.format(
            repo='org/sub', number=42, title='Fix UI', handle='/devbot', tag='work-2',
            result_file='/tmp/r2.json', checkout='/repos/root', scripts_dir='/scripts',
            reason='start', track='standard-implementation', stage='Plan', autonomy='gated',
            worktree='/repos/root-worktrees/sub/item-42', branch='item/sub/42', plan_dir='',
            reply_verb='none', next_step='start', reply_body='',
            workspace_note=pd.workspace_prompt_note('work', 'org/sub', 42, 'org/root', 'sub', '/repos/root'),
        )
        self.assertIn('Superproject workspace (`org/root` / submodule `sub`)', ws_work)
        self.assertIn('Closes org/sub#42', ws_work)
        self.assertIn('references/repositories.md', ws_work)

        ws_triage = triage_tpl.format(
            repo='org/sub', handle='/devbot', items='#42', responders='@owner',
            open_questions='none', result_file='/tmp/t.json', checkout='/repos/root',
            scripts_dir='/scripts',
            workspace_note=pd.workspace_prompt_note('triage', 'org/sub', 42, 'org/root', 'sub', '/repos/root'),
        )
        self.assertIn('Superproject workspace (`org/root` / submodule `sub`)', ws_triage)
        self.assertIn('--repo org/sub', ws_triage)


class SubmoduleWorktreeRemoval(unittest.TestCase):
    def test_clean_submodule_worktree_is_removed_and_dirty_ones_are_refused(self):
        with tempfile.TemporaryDirectory(prefix='pipeline-wt-submod-') as tmpdir:
            base = pathlib.Path(tmpdir)
            sub_src = base / 'sub-origin'
            root = base / 'root'
            wt = base / 'worktrees' / 'item-1'
            sub_src.mkdir()
            root.mkdir()
            wt.parent.mkdir(parents=True)

            for repo in (sub_src, root):
                _git(repo, 'init', '-b', 'main')
                _git(repo, 'config', 'user.name', 'Test Bot')
                _git(repo, 'config', 'user.email', 'bot@example.com')

            (sub_src / 'app.txt').write_text('v1\n', encoding='utf-8')
            _git(sub_src, 'add', 'app.txt')
            _git(sub_src, 'commit', '-m', 'init sub')

            (root / 'README.md').write_text('root\n', encoding='utf-8')
            _git(root, 'add', 'README.md')
            _git(root, 'commit', '-m', 'init root')
            _git(root, '-c', 'protocol.file.allow=always', 'submodule', 'add', str(sub_src), 'sub')
            _git(root, 'commit', '-m', 'add sub')

            _git(root, 'worktree', 'add', '-b', 'item/sub/1', str(wt), 'main')
            _git(wt, '-c', 'protocol.file.allow=always', 'submodule', 'update', '--init', 'sub')

            # Dirty untracked file inside the submodule must prevent deletion.
            scratch = wt / 'sub' / 'untracked.tmp'
            scratch.write_text('keep me\n', encoding='utf-8')
            with self.assertRaisesRegex(RuntimeError, 'uncommitted or untracked'):
                pd.remove_worktree(root, wt)
            self.assertTrue(wt.exists())

            # Dirty root file must also prevent deletion.
            scratch.unlink()
            root_scratch = wt / 'dirty.txt'
            root_scratch.write_text('keep me too\n', encoding='utf-8')
            with self.assertRaisesRegex(RuntimeError, 'uncommitted or untracked'):
                pd.remove_worktree(root, wt)
            self.assertTrue(wt.exists())

            # Once clean, removal succeeds even though the submodule is initialized.
            root_scratch.unlink()
            pd.remove_worktree(root, wt)
            self.assertFalse(wt.exists())


class WorkspacePrLinking(unittest.TestCase):
    def test_gh_project_normalize_accepts_workspace_closing_prs(self):
        def make_item(state, pr_state):
            return {
                'id': 'ITEM_1',
                'fieldValues': {'nodes': [
                    {'__typename': 'ProjectV2ItemFieldSingleSelectValue', 'name': 'In review',
                     'field': {'name': 'Status'}},
                ]},
                'content': {
                    '__typename': 'Issue',
                    'number': 42,
                    'title': 'Submodule issue',
                    'state': state,
                    'updatedAt': '2026-01-01T00:00:00Z',
                    'repository': {'nameWithOwner': 'org/sub'},
                    'closedByPullRequestsReferences': {'nodes': [
                        {'number': 9, 'state': pr_state, 'repository': {'nameWithOwner': 'org/root'}},
                    ]},
                },
            }

        open_issue, same_prs = gp.normalize(make_item('OPEN', 'OPEN'), 'org/sub', workspace='org/root')
        self.assertEqual(same_prs, set())
        self.assertEqual(open_issue['prs'], [])
        self.assertEqual(open_issue['workspace_prs'], [9])
        self.assertTrue(open_issue['pr_stage'])

        closed_issue, _ = gp.normalize(make_item('CLOSED', 'MERGED'), 'org/sub', workspace='org/root')
        self.assertEqual(closed_issue['state'], 'CLOSED')

        # Without workspace, the cross-repo PR is ignored as before.
        without_ws, _ = gp.normalize(make_item('CLOSED', 'MERGED'), 'org/sub')
        self.assertEqual(without_ws['state'], 'CLOSED_WITHOUT_MERGE')

    def test_gh_project_repo_config_propagates_workspace_and_branch_template(self):
        cfg = {
            'repo': 'org/root',
            'primary': 'org/root',
            'repositories': {
                'org/root': {'checkout': '/r/root'},
                'org/sub': {'checkout': '/r/sub', 'workspace': 'org/root', 'submodule_path': 'sub'},
            },
            'branch_template': 'item/{n}',
            'state_dir': '/state',
        }
        sub_cfg = gp.repo_config(cfg, 'org/sub')
        self.assertEqual(sub_cfg['workspace'], 'org/root')
        self.assertEqual(sub_cfg['submodule_path'], 'sub')
        self.assertEqual(sub_cfg['branch_template'], 'item/sub/{n}')

    def test_board_sync_cross_repo_references_require_explicit_repo_prefix(self):
        closing, title_refs, body_refs = bs.references(
            'org/sub', 42, 'Update pointer (#42)',
            'Closes org/sub#42\nRefs org/sub#7\nFixes #99', 'item/42', pr_repo='org/root')
        self.assertEqual(closing, {42})
        self.assertEqual(title_refs, set())
        self.assertEqual(body_refs, {7})


if __name__ == '__main__':
    unittest.main()
