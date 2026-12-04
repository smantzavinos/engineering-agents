# UC-<n> — <Use case title>

**Status:** approved <date> | proposed | imported reference, not approved as a specification
**Serves:** <UN-<n>, if user needs are tracked> · **FRs:** <FR-<n> range this use case needs>
**Source:** <the decision, issue, or conversation that produced this document>

## Participants

- **<Actor>** — <role in this flow>
- **System** — <the product>
- **<External integration>** — <if any>

## Happy path

```mermaid
sequenceDiagram
  autonumber
  actor <Actor>
  participant System
  <Actor>->>System: <first step>
  System-->><Actor>: <result>
```

## Failure paths

- **<Failure condition>:** <what the actor sees>; <what the system does> (asserted by invariant <k>)
- **<Failure condition>:** <what the actor sees>; <what the system does> (asserted by invariant <k>)

## Invariants asserted

1. <What must hold after this flow, in one sentence.> (FR-<n>)
2. <What must hold on each failure path.> (FR-<n>)

## Walkthrough

Poster: `<pages/uc-<nn>.png>` · Recording: <link> · Recorded from `<e2e/workflows/uc<nn>-<slug>.spec.ts>`

<Optional. Keep only when the owner needs to see the flow. The recording comes from the same workflow spec that tests this use case.>
