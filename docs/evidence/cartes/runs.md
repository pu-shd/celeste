# Historical Cartes workflow runs

Original outcomes are preserved, including failures, cancellations and skipped steps. These are historical metadata, not newly executed or fabricated checks. Full logs and API job/step records are in the verified snapshot.

## Run 42432344984

Workflow: **release-validation**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T01:00:46Z. Last update: 2026-11-08T01:00:58Z. Latest attempt: 1.

Head: [`c9c593da3bc102a7397285d757e44faa49bf33ec`](https://github.com/pu-shd/celeste-archive/commit/c9c593da3bc102a7397285d757e44faa49bf33ec); original branch `main`.

Snapshot: `cartes/runs/42432344984/jobs.json` and `cartes/runs/42432344984/logs/`.

### Job 128583780943

evidence; status `completed`, conclusion **success**; started 2026-11-08T01:00:49Z, completed 2026-11-08T01:00:57Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Validate release records | completed | success |
| Published assets match recorded hashes | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42432345006

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T01:00:46Z. Last update: 2026-11-08T01:01:29Z. Latest attempt: 1.

Head: [`c9c593da3bc102a7397285d757e44faa49bf33ec`](https://github.com/pu-shd/celeste-archive/commit/c9c593da3bc102a7397285d757e44faa49bf33ec); original branch `main`.

Snapshot: `cartes/runs/42432345006/jobs.json` and `cartes/runs/42432345006/logs/`.

### Job 128583781279

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T01:00:50Z, completed 2026-11-08T01:01:22Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128583781427

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T01:00:49Z, completed 2026-11-08T01:01:28Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42434194041

Workflow: **release-validation**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T01:25:28Z. Last update: 2026-11-08T01:25:40Z. Latest attempt: 1.

Head: [`7c7f28c80f0375c90f08deb02258d9f33095ec2f`](https://github.com/pu-shd/celeste-archive/commit/7c7f28c80f0375c90f08deb02258d9f33095ec2f); original branch `main`.

Snapshot: `cartes/runs/42434194041/jobs.json` and `cartes/runs/42434194041/logs/`.

### Job 128589396417

evidence; status `completed`, conclusion **success**; started 2026-11-08T01:25:31Z, completed 2026-11-08T01:25:40Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Validate release records | completed | success |
| Published assets match recorded hashes | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42434194088

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T01:25:28Z. Last update: 2026-11-08T01:26:06Z. Latest attempt: 1.

Head: [`7c7f28c80f0375c90f08deb02258d9f33095ec2f`](https://github.com/pu-shd/celeste-archive/commit/7c7f28c80f0375c90f08deb02258d9f33095ec2f); original branch `main`.

Snapshot: `cartes/runs/42434194088/jobs.json` and `cartes/runs/42434194088/logs/`.

### Job 128589396429

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T01:25:31Z, completed 2026-11-08T01:26:06Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128589396627

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T01:25:32Z, completed 2026-11-08T01:25:59Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42437139260

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T02:07:07Z. Last update: 2026-11-08T02:07:52Z. Latest attempt: 1.

Head: [`f3bf30436e325844caa119068c5ce9c37f5a4cb1`](https://github.com/pu-shd/celeste-archive/commit/f3bf30436e325844caa119068c5ce9c37f5a4cb1); original branch `main`.

Snapshot: `cartes/runs/42437139260/jobs.json` and `cartes/runs/42437139260/logs/`.

### Job 128598297584

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T02:07:10Z, completed 2026-11-08T02:07:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128598297772

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T02:07:10Z, completed 2026-11-08T02:07:39Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42437504653

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T02:12:05Z. Last update: 2026-11-08T02:12:56Z. Latest attempt: 1.

Head: [`36794ff8866bc38d43797d415b7d0e01c5ab623b`](https://github.com/pu-shd/celeste-archive/commit/36794ff8866bc38d43797d415b7d0e01c5ab623b); original branch `main`.

Snapshot: `cartes/runs/42437504653/jobs.json` and `cartes/runs/42437504653/logs/`.

### Job 128599409692

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T02:12:09Z, completed 2026-11-08T02:12:43Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128599409955

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T02:12:09Z, completed 2026-11-08T02:12:56Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42438430062

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T02:24:48Z. Last update: 2026-11-08T02:25:31Z. Latest attempt: 1.

Head: [`c33919d23158c06d1c2980af229a5e7917c71b3c`](https://github.com/pu-shd/celeste-archive/commit/c33919d23158c06d1c2980af229a5e7917c71b3c); original branch `main`.

Snapshot: `cartes/runs/42438430062/jobs.json` and `cartes/runs/42438430062/logs/`.

### Job 128602253163

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T02:24:52Z, completed 2026-11-08T02:25:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128602253523

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T02:24:52Z, completed 2026-11-08T02:25:27Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42439684449

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T02:42:43Z. Last update: 2026-11-08T02:43:28Z. Latest attempt: 1.

Head: [`dbbc227cf589ca9d0a50a3df9ee11352d7c4116d`](https://github.com/pu-shd/celeste-archive/commit/dbbc227cf589ca9d0a50a3df9ee11352d7c4116d); original branch `main`.

Snapshot: `cartes/runs/42439684449/jobs.json` and `cartes/runs/42439684449/logs/`.

### Job 128606033488

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T02:42:46Z, completed 2026-11-08T02:43:28Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128606033603

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T02:42:47Z, completed 2026-11-08T02:43:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42442020033

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T03:16:28Z. Last update: 2026-11-08T03:17:21Z. Latest attempt: 1.

Head: [`ae10c860056ebee493036b24bd23e75c6b856094`](https://github.com/pu-shd/celeste-archive/commit/ae10c860056ebee493036b24bd23e75c6b856094); original branch `main`.

Snapshot: `cartes/runs/42442020033/jobs.json` and `cartes/runs/42442020033/logs/`.

### Job 128613055870

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T03:16:31Z, completed 2026-11-08T03:17:06Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128613056019

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T03:16:32Z, completed 2026-11-08T03:17:20Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42443225938

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T03:33:37Z. Last update: 2026-11-08T03:34:26Z. Latest attempt: 1.

Head: [`1c7372daffe7ef5dec5243789bfd0dbcdbd69cce`](https://github.com/pu-shd/celeste-archive/commit/1c7372daffe7ef5dec5243789bfd0dbcdbd69cce); original branch `main`.

Snapshot: `cartes/runs/42443225938/jobs.json` and `cartes/runs/42443225938/logs/`.

### Job 128616673361

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T03:33:40Z, completed 2026-11-08T03:34:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128616673488

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T03:33:41Z, completed 2026-11-08T03:34:25Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42443495190

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T03:37:24Z. Last update: 2026-11-08T03:38:09Z. Latest attempt: 1.

Head: [`e7a810c125592072d0adc82d8add79254c1b0e34`](https://github.com/pu-shd/celeste-archive/commit/e7a810c125592072d0adc82d8add79254c1b0e34); original branch `main`.

Snapshot: `cartes/runs/42443495190/jobs.json` and `cartes/runs/42443495190/logs/`.

### Job 128617467833

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T03:37:27Z, completed 2026-11-08T03:38:02Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128617467935

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T03:37:27Z, completed 2026-11-08T03:38:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42443974606

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T03:44:38Z. Last update: 2026-11-08T03:45:14Z. Latest attempt: 1.

Head: [`f3901c79130cf293cf521cf6139bba4752f97cc6`](https://github.com/pu-shd/celeste-archive/commit/f3901c79130cf293cf521cf6139bba4752f97cc6); original branch `main`.

Snapshot: `cartes/runs/42443974606/jobs.json` and `cartes/runs/42443974606/logs/`.

### Job 128618916273

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T03:44:41Z, completed 2026-11-08T03:45:13Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128618916487

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T03:44:41Z, completed 2026-11-08T03:45:12Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42444659432

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T03:54:56Z. Last update: 2026-11-08T03:55:45Z. Latest attempt: 1.

Head: [`b907f536da5e1db1e80318f31f0e78074483cf27`](https://github.com/pu-shd/celeste-archive/commit/b907f536da5e1db1e80318f31f0e78074483cf27); original branch `verify-toolchain`.

Snapshot: `cartes/runs/42444659432/jobs.json` and `cartes/runs/42444659432/logs/`.

### Job 128620947165

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T03:55:00Z, completed 2026-11-08T03:55:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128620947381

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T03:55:00Z, completed 2026-11-08T03:55:40Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42444734090

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T03:56:04Z. Last update: 2026-11-08T03:56:50Z. Latest attempt: 1.

Head: [`b6496f5163a82fb36bb12d646e1b8090f86d47c6`](https://github.com/pu-shd/celeste-archive/commit/b6496f5163a82fb36bb12d646e1b8090f86d47c6); original branch `main`.

Snapshot: `cartes/runs/42444734090/jobs.json` and `cartes/runs/42444734090/logs/`.

### Job 128621167885

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T03:56:08Z, completed 2026-11-08T03:56:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128621167978

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T03:56:08Z, completed 2026-11-08T03:56:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42444886119

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T03:58:31Z. Last update: 2026-11-08T03:59:18Z. Latest attempt: 1.

Head: [`985e3ef9eaf3e9e1b55ef75f79fb6e1d0dc0167d`](https://github.com/pu-shd/celeste-archive/commit/985e3ef9eaf3e9e1b55ef75f79fb6e1d0dc0167d); original branch `main`.

Snapshot: `cartes/runs/42444886119/jobs.json` and `cartes/runs/42444886119/logs/`.

### Job 128621626172

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T03:58:34Z, completed 2026-11-08T03:59:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128621626420

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T03:58:34Z, completed 2026-11-08T03:59:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42444957009

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T03:59:41Z. Last update: 2026-11-08T04:00:21Z. Latest attempt: 1.

Head: [`89b6491752b2a3146df1cbd1ff87cc887fd91bb8`](https://github.com/pu-shd/celeste-archive/commit/89b6491752b2a3146df1cbd1ff87cc887fd91bb8); original branch `main`.

Snapshot: `cartes/runs/42444957009/jobs.json` and `cartes/runs/42444957009/logs/`.

### Job 128621840211

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T03:59:45Z, completed 2026-11-08T04:00:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128621840333

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T03:59:45Z, completed 2026-11-08T04:00:20Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42445532245

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T04:07:43Z. Last update: 2026-11-08T04:08:34Z. Latest attempt: 1.

Head: [`56ba50a8c25358b473c7796915a23f98a54f3fe5`](https://github.com/pu-shd/celeste-archive/commit/56ba50a8c25358b473c7796915a23f98a54f3fe5); original branch `main`.

Snapshot: `cartes/runs/42445532245/jobs.json` and `cartes/runs/42445532245/logs/`.

### Job 128623541854

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T04:07:46Z, completed 2026-11-08T04:08:19Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128623541984

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T04:07:46Z, completed 2026-11-08T04:08:34Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42446546528

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T04:22:20Z. Last update: 2026-11-08T04:22:57Z. Latest attempt: 1.

Head: [`d87a797c681ae27291605f581173285f47dacc0a`](https://github.com/pu-shd/celeste-archive/commit/d87a797c681ae27291605f581173285f47dacc0a); original branch `main`.

Snapshot: `cartes/runs/42446546528/jobs.json` and `cartes/runs/42446546528/logs/`.

### Job 128626555580

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T04:22:23Z, completed 2026-11-08T04:22:55Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128626555696

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T04:22:23Z, completed 2026-11-08T04:22:57Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42446938501

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T04:28:11Z. Last update: 2026-11-08T04:28:56Z. Latest attempt: 1.

Head: [`ba6b872bec0c2d152c0ba092ef3347a08c70fc2b`](https://github.com/pu-shd/celeste-archive/commit/ba6b872bec0c2d152c0ba092ef3347a08c70fc2b); original branch `main`.

Snapshot: `cartes/runs/42446938501/jobs.json` and `cartes/runs/42446938501/logs/`.

### Job 128627746727

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T04:28:14Z, completed 2026-11-08T04:28:55Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128627746804

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T04:28:14Z, completed 2026-11-08T04:28:44Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42454821762

Workflow: **upstream-check**. Event: `schedule`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T06:27:31Z. Last update: 2026-11-08T06:27:43Z. Latest attempt: 1.

Head: [`ba6b872bec0c2d152c0ba092ef3347a08c70fc2b`](https://github.com/pu-shd/celeste-archive/commit/ba6b872bec0c2d152c0ba092ef3347a08c70fc2b); original branch `main`.

Snapshot: `cartes/runs/42454821762/jobs.json` and `cartes/runs/42454821762/logs/`.

### Job 128651490593

check; status `completed`, conclusion **success**; started 2026-11-08T06:27:34Z, completed 2026-11-08T06:27:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Compare lock with upstream tags | completed | success |
| Run actions/upload-artifact&#64;cf430e030ddbb5b0abf93d22962f4752f3646cd9 | completed | skipped |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128651527955

propose; status `completed`, conclusion **skipped**; started 2026-11-08T06:27:43Z, completed 2026-11-08T06:27:43Z.

| Step | Status | Conclusion |
| --- | --- | --- |

## Run 42486949551

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T13:51:36Z. Last update: 2026-11-08T13:52:12Z. Latest attempt: 1.

Head: [`3825b27829e1909d13f8a889822e2805b7d6b735`](https://github.com/pu-shd/celeste-archive/commit/3825b27829e1909d13f8a889822e2805b7d6b735); original branch `main`.

Snapshot: `cartes/runs/42486949551/jobs.json` and `cartes/runs/42486949551/logs/`.

### Job 128750787490

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T13:51:39Z, completed 2026-11-08T13:52:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128750787789

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T13:51:39Z, completed 2026-11-08T13:52:12Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42490085256

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T14:29:57Z. Last update: 2026-11-08T14:30:48Z. Latest attempt: 1.

Head: [`96c634b1acfd2226803efb9902c64432933100f8`](https://github.com/pu-shd/celeste-archive/commit/96c634b1acfd2226803efb9902c64432933100f8); original branch `main`.

Snapshot: `cartes/runs/42490085256/jobs.json` and `cartes/runs/42490085256/logs/`.

### Job 128760363725

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T14:30:00Z, completed 2026-11-08T14:30:47Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128760363898

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T14:30:00Z, completed 2026-11-08T14:30:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42491479343

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-08T14:46:52Z. Last update: 2026-11-08T14:47:38Z. Latest attempt: 1.

Head: [`6fd250414c3ad22ee391ada0bce31e197ce0c83a`](https://github.com/pu-shd/celeste-archive/commit/6fd250414c3ad22ee391ada0bce31e197ce0c83a); original branch `main`.

Snapshot: `cartes/runs/42491479343/jobs.json` and `cartes/runs/42491479343/logs/`.

### Job 128764604046

lint-and-test; status `completed`, conclusion **failure**; started 2026-11-08T14:46:56Z, completed 2026-11-08T14:47:33Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | failure |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128764604333

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T14:46:56Z, completed 2026-11-08T14:47:37Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42491549325

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T14:47:45Z. Last update: 2026-11-08T14:48:32Z. Latest attempt: 1.

Head: [`4c3e169de8394c6ab09c4f6c032f0d7571eb1051`](https://github.com/pu-shd/celeste-archive/commit/4c3e169de8394c6ab09c4f6c032f0d7571eb1051); original branch `main`.

Snapshot: `cartes/runs/42491549325/jobs.json` and `cartes/runs/42491549325/logs/`.

### Job 128764819982

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T14:47:48Z, completed 2026-11-08T14:48:22Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128764820208

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T14:47:48Z, completed 2026-11-08T14:48:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42491687183

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T14:49:27Z. Last update: 2026-11-08T14:50:11Z. Latest attempt: 1.

Head: [`467d2e3fe5cb9744f30e1ffa872aaf9d3af95cf7`](https://github.com/pu-shd/celeste-archive/commit/467d2e3fe5cb9744f30e1ffa872aaf9d3af95cf7); original branch `main`.

Snapshot: `cartes/runs/42491687183/jobs.json` and `cartes/runs/42491687183/logs/`.

### Job 128765239533

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T14:49:30Z, completed 2026-11-08T14:50:03Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128765239758

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T14:49:30Z, completed 2026-11-08T14:50:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42494530828

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T15:23:01Z. Last update: 2026-11-08T15:23:39Z. Latest attempt: 1.

Head: [`843aae8f8835bff923680b99bd45373722334d54`](https://github.com/pu-shd/celeste-archive/commit/843aae8f8835bff923680b99bd45373722334d54); original branch `ws/T0.1-owner-decisions`.

Snapshot: `cartes/runs/42494530828/jobs.json` and `cartes/runs/42494530828/logs/`.

### Job 128773849615

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T15:23:04Z, completed 2026-11-08T15:23:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128773849806

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T15:23:04Z, completed 2026-11-08T15:23:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42495055746

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T15:29:27Z. Last update: 2026-11-08T15:30:15Z. Latest attempt: 1.

Head: [`3c0dea3c1c1499d5aa54f8f2ed27d3f425a37f8e`](https://github.com/pu-shd/celeste-archive/commit/3c0dea3c1c1499d5aa54f8f2ed27d3f425a37f8e); original branch `ws/T0.2-import-parity`.

Snapshot: `cartes/runs/42495055746/jobs.json` and `cartes/runs/42495055746/logs/`.

### Job 128775514443

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T15:29:31Z, completed 2026-11-08T15:29:59Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128775514605

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T15:29:31Z, completed 2026-11-08T15:30:14Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42495430615

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T15:33:42Z. Last update: 2026-11-08T15:34:22Z. Latest attempt: 1.

Head: [`cc6b6b15a02237093193229805bbc56bb9662184`](https://github.com/pu-shd/celeste-archive/commit/cc6b6b15a02237093193229805bbc56bb9662184); original branch `ws/T0.3-pin-fork`.

Snapshot: `cartes/runs/42495430615/jobs.json` and `cartes/runs/42495430615/logs/`.

### Job 128776631042

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T15:33:46Z, completed 2026-11-08T15:34:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128776631289

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T15:33:45Z, completed 2026-11-08T15:34:19Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42495921655

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T15:39:36Z. Last update: 2026-11-08T15:40:22Z. Latest attempt: 1.

Head: [`7e8ab4173e3f9b1d5e93faa900abb22d5680fb2f`](https://github.com/pu-shd/celeste-archive/commit/7e8ab4173e3f9b1d5e93faa900abb22d5680fb2f); original branch `ws/T0.3-pin-fork`.

Snapshot: `cartes/runs/42495921655/jobs.json` and `cartes/runs/42495921655/logs/`.

### Job 128778141288

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T15:39:39Z, completed 2026-11-08T15:40:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128778141548

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T15:39:40Z, completed 2026-11-08T15:40:14Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42496288253

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T15:43:55Z. Last update: 2026-11-08T15:44:43Z. Latest attempt: 1.

Head: [`ef86130d087cc0b3e4db4f76dd9208f256f176cc`](https://github.com/pu-shd/celeste-archive/commit/ef86130d087cc0b3e4db4f76dd9208f256f176cc); original branch `ws/T0.3-pin-fork`.

Snapshot: `cartes/runs/42496288253/jobs.json` and `cartes/runs/42496288253/logs/`.

### Job 128779240831

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T15:43:59Z, completed 2026-11-08T15:44:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128779240863

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T15:43:59Z, completed 2026-11-08T15:44:34Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42496433617

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T15:45:38Z. Last update: 2026-11-08T15:46:23Z. Latest attempt: 1.

Head: [`2c93495627f26cceed9d4a5a4ef6e90abb622763`](https://github.com/pu-shd/celeste-archive/commit/2c93495627f26cceed9d4a5a4ef6e90abb622763); original branch `ws/T0.4-link-map-gate`.

Snapshot: `cartes/runs/42496433617/jobs.json` and `cartes/runs/42496433617/logs/`.

### Job 128779671478

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T15:45:42Z, completed 2026-11-08T15:46:16Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128779671710

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T15:45:42Z, completed 2026-11-08T15:46:23Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42496953728

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T15:51:58Z. Last update: 2026-11-08T15:52:47Z. Latest attempt: 1.

Head: [`bd9c9b3b05274f88dcd416f789b05d841af2d6cb`](https://github.com/pu-shd/celeste-archive/commit/bd9c9b3b05274f88dcd416f789b05d841af2d6cb); original branch `ws/T0.4-link-map-gate`.

Snapshot: `cartes/runs/42496953728/jobs.json` and `cartes/runs/42496953728/logs/`.

### Job 128781237620

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T15:52:01Z, completed 2026-11-08T15:52:46Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128781237701

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T15:52:02Z, completed 2026-11-08T15:52:35Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42498823849

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T16:13:54Z. Last update: 2026-11-08T16:14:34Z. Latest attempt: 1.

Head: [`955a2b3496ca954e47803a8b055ebddaf2fbf080`](https://github.com/pu-shd/celeste-archive/commit/955a2b3496ca954e47803a8b055ebddaf2fbf080); original branch `ws/T0.5-reuse-inputs`.

Snapshot: `cartes/runs/42498823849/jobs.json` and `cartes/runs/42498823849/logs/`.

### Job 128786891206

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T16:13:57Z, completed 2026-11-08T16:14:32Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128786891305

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T16:13:57Z, completed 2026-11-08T16:14:33Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42499700659

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T16:24:06Z. Last update: 2026-11-08T16:25:08Z. Latest attempt: 1.

Head: [`971bab3fb29fbb145ea9db6db4cf4a1227af58ca`](https://github.com/pu-shd/celeste-archive/commit/971bab3fb29fbb145ea9db6db4cf4a1227af58ca); original branch `ws/T0.5-reuse-inputs`.

Snapshot: `cartes/runs/42499700659/jobs.json` and `cartes/runs/42499700659/logs/`.

### Job 128789553505

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T16:24:09Z, completed 2026-11-08T16:24:43Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128789553648

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T16:24:10Z, completed 2026-11-08T16:25:08Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42503397051

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T17:07:54Z. Last update: 2026-11-08T17:08:46Z. Latest attempt: 1.

Head: [`d34e04e1ff31c57708c28240e0c8c527fee5dbd2`](https://github.com/pu-shd/celeste-archive/commit/d34e04e1ff31c57708c28240e0c8c527fee5dbd2); original branch `ws/T0.6-scan-inputs`.

Snapshot: `cartes/runs/42503397051/jobs.json` and `cartes/runs/42503397051/logs/`.

### Job 128800773044

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T17:07:57Z, completed 2026-11-08T17:08:29Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128800773170

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T17:07:58Z, completed 2026-11-08T17:08:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42505517873

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T17:33:03Z. Last update: 2026-11-08T17:33:41Z. Latest attempt: 1.

Head: [`a506edb6916e9d6e533623dc967600102854e879`](https://github.com/pu-shd/celeste-archive/commit/a506edb6916e9d6e533623dc967600102854e879); original branch `ws/T0.6-scan-inputs`.

Snapshot: `cartes/runs/42505517873/jobs.json` and `cartes/runs/42505517873/logs/`.

### Job 128807170341

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T17:33:06Z, completed 2026-11-08T17:33:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128807170462

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T17:33:06Z, completed 2026-11-08T17:33:40Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42505660452

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T17:34:44Z. Last update: 2026-11-08T17:35:30Z. Latest attempt: 1.

Head: [`d746325a45f14e41aaf3e011d50718168d60f2af`](https://github.com/pu-shd/celeste-archive/commit/d746325a45f14e41aaf3e011d50718168d60f2af); original branch `ws/T0.6-native-pin`.

Snapshot: `cartes/runs/42505660452/jobs.json` and `cartes/runs/42505660452/logs/`.

### Job 128807610045

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T17:34:47Z, completed 2026-11-08T17:35:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128807610385

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T17:34:47Z, completed 2026-11-08T17:35:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42506050653

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T17:39:32Z. Last update: 2026-11-08T17:40:06Z. Latest attempt: 1.

Head: [`7edd77dcabbdb1c7967f2575045d5b5dfad8749b`](https://github.com/pu-shd/celeste-archive/commit/7edd77dcabbdb1c7967f2575045d5b5dfad8749b); original branch `ws/T0.7-native-pin`.

Snapshot: `cartes/runs/42506050653/jobs.json` and `cartes/runs/42506050653/logs/`.

### Job 128808817353

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T17:39:34Z, completed 2026-11-08T17:40:03Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128808817534

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T17:39:34Z, completed 2026-11-08T17:40:06Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42506293050

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T17:42:26Z. Last update: 2026-11-08T17:43:10Z. Latest attempt: 1.

Head: [`6fc1fac1ac9bbced83ef52970e2644deb5bea90a`](https://github.com/pu-shd/celeste-archive/commit/6fc1fac1ac9bbced83ef52970e2644deb5bea90a); original branch `ws/T0.7-native-pin`.

Snapshot: `cartes/runs/42506293050/jobs.json` and `cartes/runs/42506293050/logs/`.

### Job 128809540817

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T17:42:29Z, completed 2026-11-08T17:43:05Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128809541052

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T17:42:29Z, completed 2026-11-08T17:43:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42506480597

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T17:44:47Z. Last update: 2026-11-08T17:45:31Z. Latest attempt: 1.

Head: [`ba33f7ce5544e7db08a3b7b4c03c2dc84f560282`](https://github.com/pu-shd/celeste-archive/commit/ba33f7ce5544e7db08a3b7b4c03c2dc84f560282); original branch `ws/T0.6-native-pin`.

Snapshot: `cartes/runs/42506480597/jobs.json` and `cartes/runs/42506480597/logs/`.

### Job 128810111963

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T17:44:50Z, completed 2026-11-08T17:45:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128810112129

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T17:44:50Z, completed 2026-11-08T17:45:26Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42506862804

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T17:49:23Z. Last update: 2026-11-08T17:50:12Z. Latest attempt: 1.

Head: [`4ede9dcf853bd72bf4cd7bf14c5876f0cfa8ab2b`](https://github.com/pu-shd/celeste-archive/commit/4ede9dcf853bd72bf4cd7bf14c5876f0cfa8ab2b); original branch `ws/T0.6-native-pin`.

Snapshot: `cartes/runs/42506862804/jobs.json` and `cartes/runs/42506862804/logs/`.

### Job 128811265044

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T17:49:26Z, completed 2026-11-08T17:49:56Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128811265308

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T17:49:27Z, completed 2026-11-08T17:50:11Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42507428530

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T17:56:16Z. Last update: 2026-11-08T17:56:53Z. Latest attempt: 1.

Head: [`04e4757d6302f301d051ebfb8722bf4af95a0641`](https://github.com/pu-shd/celeste-archive/commit/04e4757d6302f301d051ebfb8722bf4af95a0641); original branch `ws/T0.6-native-pin`.

Snapshot: `cartes/runs/42507428530/jobs.json` and `cartes/runs/42507428530/logs/`.

### Job 128812979767

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T17:56:19Z, completed 2026-11-08T17:56:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128812979962

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T17:56:19Z, completed 2026-11-08T17:56:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42507685419

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T17:59:34Z. Last update: 2026-11-08T18:00:25Z. Latest attempt: 1.

Head: [`fc169c564216b9d82b945edba879492fd070eda9`](https://github.com/pu-shd/celeste-archive/commit/fc169c564216b9d82b945edba879492fd070eda9); original branch `ws/T1.1-ipro-memo`.

Snapshot: `cartes/runs/42507685419/jobs.json` and `cartes/runs/42507685419/logs/`.

### Job 128813779392

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T17:59:37Z, completed 2026-11-08T18:00:24Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128813779544

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T17:59:37Z, completed 2026-11-08T18:00:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42508823084

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T18:12:37Z. Last update: 2026-11-08T18:13:29Z. Latest attempt: 1.

Head: [`4dc62e1248cb0fcfda87593ce4c00588f278eff7`](https://github.com/pu-shd/celeste-archive/commit/4dc62e1248cb0fcfda87593ce4c00588f278eff7); original branch `main`.

Snapshot: `cartes/runs/42508823084/jobs.json` and `cartes/runs/42508823084/logs/`.

### Job 128817227689

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T18:12:40Z, completed 2026-11-08T18:13:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128817227883

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T18:12:42Z, completed 2026-11-08T18:13:28Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42509487178

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T18:20:13Z. Last update: 2026-11-08T18:20:58Z. Latest attempt: 1.

Head: [`965d23c0205698b21c279424f8ad722ac206df65`](https://github.com/pu-shd/celeste-archive/commit/965d23c0205698b21c279424f8ad722ac206df65); original branch `ws/T1.2-native-html-gate`.

Snapshot: `cartes/runs/42509487178/jobs.json` and `cartes/runs/42509487178/logs/`.

### Job 128819230205

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T18:20:16Z, completed 2026-11-08T18:20:58Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128819230405

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T18:20:16Z, completed 2026-11-08T18:20:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42509945839

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T18:25:31Z. Last update: 2026-11-08T18:26:22Z. Latest attempt: 1.

Head: [`31fb84d181dfaea62f5a84f82698d22872bf37db`](https://github.com/pu-shd/celeste-archive/commit/31fb84d181dfaea62f5a84f82698d22872bf37db); original branch `ws/T1.2-native-html-gate`.

Snapshot: `cartes/runs/42509945839/jobs.json` and `cartes/runs/42509945839/logs/`.

### Job 128820613272

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T18:25:35Z, completed 2026-11-08T18:26:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128820613555

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T18:25:35Z, completed 2026-11-08T18:26:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42510200008

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T18:28:45Z. Last update: 2026-11-08T18:29:29Z. Latest attempt: 1.

Head: [`eeeb90f6083e0173bd99b24bc37e211fec576731`](https://github.com/pu-shd/celeste-archive/commit/eeeb90f6083e0173bd99b24bc37e211fec576731); original branch `ws/T1.2-native-html-gate`.

Snapshot: `cartes/runs/42510200008/jobs.json` and `cartes/runs/42510200008/logs/`.

### Job 128821406428

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T18:28:48Z, completed 2026-11-08T18:29:24Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128821406577

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T18:28:49Z, completed 2026-11-08T18:29:28Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42510353085

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T18:30:37Z. Last update: 2026-11-08T18:31:27Z. Latest attempt: 1.

Head: [`ac03a29ed218e8bbd2766926ad1745a8c8442e3b`](https://github.com/pu-shd/celeste-archive/commit/ac03a29ed218e8bbd2766926ad1745a8c8442e3b); original branch `ws/T1.2-progress`.

Snapshot: `cartes/runs/42510353085/jobs.json` and `cartes/runs/42510353085/logs/`.

### Job 128821867627

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T18:30:40Z, completed 2026-11-08T18:31:26Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128821867786

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T18:30:40Z, completed 2026-11-08T18:31:16Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42510555879

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T18:32:57Z. Last update: 2026-11-08T18:33:47Z. Latest attempt: 1.

Head: [`86a4068371dd05b5574211e2978f33827cef6398`](https://github.com/pu-shd/celeste-archive/commit/86a4068371dd05b5574211e2978f33827cef6398); original branch `ws/T1.2-native-html-gate`.

Snapshot: `cartes/runs/42510555879/jobs.json` and `cartes/runs/42510555879/logs/`.

### Job 128822470348

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T18:33:01Z, completed 2026-11-08T18:33:34Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128822470640

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T18:33:01Z, completed 2026-11-08T18:33:46Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42510613717

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T18:33:37Z. Last update: 2026-11-08T18:34:23Z. Latest attempt: 1.

Head: [`76570822b98dc19be99eb3cb7dce06a7bfe49728`](https://github.com/pu-shd/celeste-archive/commit/76570822b98dc19be99eb3cb7dce06a7bfe49728); original branch `ws/T1.2-progress`.

Snapshot: `cartes/runs/42510613717/jobs.json` and `cartes/runs/42510613717/logs/`.

### Job 128822644315

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T18:33:40Z, completed 2026-11-08T18:34:19Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128822644563

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T18:33:40Z, completed 2026-11-08T18:34:23Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42510964239

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T18:37:52Z. Last update: 2026-11-08T18:38:38Z. Latest attempt: 1.

Head: [`49199c139ddfc309f219c449c0e1d6273d000bab`](https://github.com/pu-shd/celeste-archive/commit/49199c139ddfc309f219c449c0e1d6273d000bab); original branch `ws/T1.2-native-html-gate`.

Snapshot: `cartes/runs/42510964239/jobs.json` and `cartes/runs/42510964239/logs/`.

### Job 128823714076

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T18:37:55Z, completed 2026-11-08T18:38:27Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128823714375

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T18:37:56Z, completed 2026-11-08T18:38:37Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42511295624

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T18:42:01Z. Last update: 2026-11-08T18:42:46Z. Latest attempt: 1.

Head: [`17378db20f6cb216b1720f4229ff4b4a226801c0`](https://github.com/pu-shd/celeste-archive/commit/17378db20f6cb216b1720f4229ff4b4a226801c0); original branch `ws/T1.2-native-html-gate`.

Snapshot: `cartes/runs/42511295624/jobs.json` and `cartes/runs/42511295624/logs/`.

### Job 128824730767

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T18:42:04Z, completed 2026-11-08T18:42:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128824730940

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T18:42:04Z, completed 2026-11-08T18:42:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42512458443

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T18:56:12Z. Last update: 2026-11-08T18:56:53Z. Latest attempt: 1.

Head: [`59f85ce94cd3c82a983f067ddf3741b845ea4b43`](https://github.com/pu-shd/celeste-archive/commit/59f85ce94cd3c82a983f067ddf3741b845ea4b43); original branch `ws/T1.2-native-html-gate`.

Snapshot: `cartes/runs/42512458443/jobs.json` and `cartes/runs/42512458443/logs/`.

### Job 128828268226

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T18:56:15Z, completed 2026-11-08T18:56:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128828268601

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T18:56:16Z, completed 2026-11-08T18:56:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42515029090

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T19:26:12Z. Last update: 2026-11-08T19:26:54Z. Latest attempt: 1.

Head: [`b06c04990c6460ddddd9ed596b7078166940e395`](https://github.com/pu-shd/celeste-archive/commit/b06c04990c6460ddddd9ed596b7078166940e395); original branch `ws/T2.1-progress`.

Snapshot: `cartes/runs/42515029090/jobs.json` and `cartes/runs/42515029090/logs/`.

### Job 128836065726

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T19:26:16Z, completed 2026-11-08T19:26:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128836065913

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T19:26:16Z, completed 2026-11-08T19:26:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42515043939

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T19:26:23Z. Last update: 2026-11-08T19:27:02Z. Latest attempt: 1.

Head: [`3296d1310d080329bc8ddb8652a5924315a04020`](https://github.com/pu-shd/celeste-archive/commit/3296d1310d080329bc8ddb8652a5924315a04020); original branch `ws/T2.1-native-vectors`.

Snapshot: `cartes/runs/42515043939/jobs.json` and `cartes/runs/42515043939/logs/`.

### Job 128836112559

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T19:26:27Z, completed 2026-11-08T19:27:01Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128836112992

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T19:26:27Z, completed 2026-11-08T19:26:59Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42515215548

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T19:28:31Z. Last update: 2026-11-08T19:29:19Z. Latest attempt: 1.

Head: [`573f43ede533baa19707a8dabbd7b91b1de7e88a`](https://github.com/pu-shd/celeste-archive/commit/573f43ede533baa19707a8dabbd7b91b1de7e88a); original branch `ws/T2.1-native-vectors`.

Snapshot: `cartes/runs/42515215548/jobs.json` and `cartes/runs/42515215548/logs/`.

### Job 128836647756

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T19:28:34Z, completed 2026-11-08T19:29:08Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128836648085

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T19:28:35Z, completed 2026-11-08T19:29:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42515762739

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T19:35:21Z. Last update: 2026-11-08T19:36:14Z. Latest attempt: 1.

Head: [`6f7949211f6f686ecd5efff05efccd33f07ff67c`](https://github.com/pu-shd/celeste-archive/commit/6f7949211f6f686ecd5efff05efccd33f07ff67c); original branch `ws/T2.1-native-vectors`.

Snapshot: `cartes/runs/42515762739/jobs.json` and `cartes/runs/42515762739/logs/`.

### Job 128838306983

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T19:35:28Z, completed 2026-11-08T19:36:14Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128838320603

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T19:35:27Z, completed 2026-11-08T19:36:01Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42516510371

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T19:44:07Z. Last update: 2026-11-08T19:44:59Z. Latest attempt: 1.

Head: [`6f9449f5bcb4971124eb2c2579f03829df15b4b5`](https://github.com/pu-shd/celeste-archive/commit/6f9449f5bcb4971124eb2c2579f03829df15b4b5); original branch `ws/T2.1-native-vectors`.

Snapshot: `cartes/runs/42516510371/jobs.json` and `cartes/runs/42516510371/logs/`.

### Job 128840594761

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T19:44:11Z, completed 2026-11-08T19:44:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128840594935

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T19:44:11Z, completed 2026-11-08T19:44:58Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42517036042

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T19:50:23Z. Last update: 2026-11-08T19:51:06Z. Latest attempt: 1.

Head: [`b7d820b3cea6c375a9a44264f936e56f0fda7f6a`](https://github.com/pu-shd/celeste-archive/commit/b7d820b3cea6c375a9a44264f936e56f0fda7f6a); original branch `ws/T2.2-native-fcl`.

Snapshot: `cartes/runs/42517036042/jobs.json` and `cartes/runs/42517036042/logs/`.

### Job 128842207426

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T19:50:26Z, completed 2026-11-08T19:51:06Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128842207768

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T19:50:26Z, completed 2026-11-08T19:50:54Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42517134207

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T19:51:34Z. Last update: 2026-11-08T19:52:18Z. Latest attempt: 1.

Head: [`86acf63d5491cf0894512c71e18d62b15658d3ba`](https://github.com/pu-shd/celeste-archive/commit/86acf63d5491cf0894512c71e18d62b15658d3ba); original branch `ws/T2.2-progress`.

Snapshot: `cartes/runs/42517134207/jobs.json` and `cartes/runs/42517134207/logs/`.

### Job 128842512224

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T19:51:37Z, completed 2026-11-08T19:52:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128842512512

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T19:51:37Z, completed 2026-11-08T19:52:05Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42517213484

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T19:52:30Z. Last update: 2026-11-08T19:53:20Z. Latest attempt: 1.

Head: [`635b83b10c2cc3dd14580658a8a6af80cf2a190c`](https://github.com/pu-shd/celeste-archive/commit/635b83b10c2cc3dd14580658a8a6af80cf2a190c); original branch `ws/T2.2-native-fcl`.

Snapshot: `cartes/runs/42517213484/jobs.json` and `cartes/runs/42517213484/logs/`.

### Job 128842748976

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T19:52:33Z, completed 2026-11-08T19:53:19Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128842749150

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T19:52:33Z, completed 2026-11-08T19:53:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42517480920

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T19:55:47Z. Last update: 2026-11-08T19:56:39Z. Latest attempt: 1.

Head: [`9d91707cf8d48ebb5aaf7e9bee1f24e01bf9eb1c`](https://github.com/pu-shd/celeste-archive/commit/9d91707cf8d48ebb5aaf7e9bee1f24e01bf9eb1c); original branch `ws/T2.2-native-fcl`.

Snapshot: `cartes/runs/42517480920/jobs.json` and `cartes/runs/42517480920/logs/`.

### Job 128843560468

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T19:55:50Z, completed 2026-11-08T19:56:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128843560619

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T19:55:50Z, completed 2026-11-08T19:56:20Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42517745759

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T19:59:08Z. Last update: 2026-11-08T19:59:45Z. Latest attempt: 1.

Head: [`7f9a0f3fbcd64338abcfd586dc24ded38fb92eca`](https://github.com/pu-shd/celeste-archive/commit/7f9a0f3fbcd64338abcfd586dc24ded38fb92eca); original branch `ws/T3.1-no-realsky`.

Snapshot: `cartes/runs/42517745759/jobs.json` and `cartes/runs/42517745759/logs/`.

### Job 128844381986

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T19:59:11Z, completed 2026-11-08T19:59:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128844382124

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T19:59:11Z, completed 2026-11-08T19:59:44Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42517838412

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:00:15Z. Last update: 2026-11-08T20:01:10Z. Latest attempt: 1.

Head: [`e066be7ca1f81f5b714b47bdb239578ddc1744ec`](https://github.com/pu-shd/celeste-archive/commit/e066be7ca1f81f5b714b47bdb239578ddc1744ec); original branch `ws/T2.2-native-fcl`.

Snapshot: `cartes/runs/42517838412/jobs.json` and `cartes/runs/42517838412/logs/`.

### Job 128844660500

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:00:23Z, completed 2026-11-08T20:01:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128844660772

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:00:18Z, completed 2026-11-08T20:00:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42518431553

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:06:51Z. Last update: 2026-11-08T20:07:42Z. Latest attempt: 1.

Head: [`9ac6404327811e2a60589dc0f58520d4915dd051`](https://github.com/pu-shd/celeste-archive/commit/9ac6404327811e2a60589dc0f58520d4915dd051); original branch `ws/T2.2-native-fcl`.

Snapshot: `cartes/runs/42518431553/jobs.json` and `cartes/runs/42518431553/logs/`.

### Job 128846439062

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:06:54Z, completed 2026-11-08T20:07:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128846439200

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:06:54Z, completed 2026-11-08T20:07:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42518950707

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:12:39Z. Last update: 2026-11-08T20:13:25Z. Latest attempt: 1.

Head: [`4777fb8d468df968d07b20aab219ce9eaa28786d`](https://github.com/pu-shd/celeste-archive/commit/4777fb8d468df968d07b20aab219ce9eaa28786d); original branch `ws/T3.1-no-realsky`.

Snapshot: `cartes/runs/42518950707/jobs.json` and `cartes/runs/42518950707/logs/`.

### Job 128847998800

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:12:43Z, completed 2026-11-08T20:13:24Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128847998927

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:12:42Z, completed 2026-11-08T20:13:16Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42519298373

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:16:44Z. Last update: 2026-11-08T20:17:21Z. Latest attempt: 1.

Head: [`8cd6877f8c013a6048ccfbd39bb2f6e3656e5664`](https://github.com/pu-shd/celeste-archive/commit/8cd6877f8c013a6048ccfbd39bb2f6e3656e5664); original branch `ws/T3.1-no-realsky`.

Snapshot: `cartes/runs/42519298373/jobs.json` and `cartes/runs/42519298373/logs/`.

### Job 128849060648

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:16:47Z, completed 2026-11-08T20:17:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128849060771

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:16:47Z, completed 2026-11-08T20:17:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42519385618

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:17:45Z. Last update: 2026-11-08T20:18:32Z. Latest attempt: 1.

Head: [`58498c54f618f9be5cff387c7c5bed0b49bc88a1`](https://github.com/pu-shd/celeste-archive/commit/58498c54f618f9be5cff387c7c5bed0b49bc88a1); original branch `ws/T3.1-progress`.

Snapshot: `cartes/runs/42519385618/jobs.json` and `cartes/runs/42519385618/logs/`.

### Job 128849323679

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:17:48Z, completed 2026-11-08T20:18:22Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128849323930

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:17:49Z, completed 2026-11-08T20:18:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42519671712

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:21:03Z. Last update: 2026-11-08T20:21:51Z. Latest attempt: 1.

Head: [`c08a25143cb2573c17f98816edc07bdd0100910b`](https://github.com/pu-shd/celeste-archive/commit/c08a25143cb2573c17f98816edc07bdd0100910b); original branch `ws/T3.1-no-realsky`.

Snapshot: `cartes/runs/42519671712/jobs.json` and `cartes/runs/42519671712/logs/`.

### Job 128850187669

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:21:06Z, completed 2026-11-08T20:21:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128850187858

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:21:06Z, completed 2026-11-08T20:21:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42519689303

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:21:15Z. Last update: 2026-11-08T20:22:00Z. Latest attempt: 1.

Head: [`9a15c9310be3a61586da27dbdee0b0d646afc7b8`](https://github.com/pu-shd/celeste-archive/commit/9a15c9310be3a61586da27dbdee0b0d646afc7b8); original branch `ws/T3.1-progress`.

Snapshot: `cartes/runs/42519689303/jobs.json` and `cartes/runs/42519689303/logs/`.

### Job 128850242755

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:21:19Z, completed 2026-11-08T20:21:54Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128850242889

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:21:19Z, completed 2026-11-08T20:22:00Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42520204919

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:27:25Z. Last update: 2026-11-08T20:28:09Z. Latest attempt: 1.

Head: [`f85bf430d68b723e7edfe1e48a1ce127c4d1fba6`](https://github.com/pu-shd/celeste-archive/commit/f85bf430d68b723e7edfe1e48a1ce127c4d1fba6); original branch `ws/T3.1-no-realsky`.

Snapshot: `cartes/runs/42520204919/jobs.json` and `cartes/runs/42520204919/logs/`.

### Job 128851834447

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:27:28Z, completed 2026-11-08T20:28:08Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128851834764

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:27:28Z, completed 2026-11-08T20:28:02Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42520758844

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:33:48Z. Last update: 2026-11-08T20:34:37Z. Latest attempt: 1.

Head: [`d5a39a49ae976b92df55518b8db9297656079f14`](https://github.com/pu-shd/celeste-archive/commit/d5a39a49ae976b92df55518b8db9297656079f14); original branch `ws/T3.1-no-realsky`.

Snapshot: `cartes/runs/42520758844/jobs.json` and `cartes/runs/42520758844/logs/`.

### Job 128853498163

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:33:51Z, completed 2026-11-08T20:34:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128853498384

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:33:51Z, completed 2026-11-08T20:34:28Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42521450340

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:42:04Z. Last update: 2026-11-08T20:42:48Z. Latest attempt: 1.

Head: [`84d281bb1eb71253fee3e98e12403ab09efeb8be`](https://github.com/pu-shd/celeste-archive/commit/84d281bb1eb71253fee3e98e12403ab09efeb8be); original branch `ws/T3.1-no-realsky`.

Snapshot: `cartes/runs/42521450340/jobs.json` and `cartes/runs/42521450340/logs/`.

### Job 128855632742

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:42:07Z, completed 2026-11-08T20:42:37Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128855633059

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:42:07Z, completed 2026-11-08T20:42:47Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42521602822

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T20:43:53Z. Last update: 2026-11-08T20:44:33Z. Latest attempt: 1.

Head: [`e7c22695a5fddac97213b571affebba9afb17345`](https://github.com/pu-shd/celeste-archive/commit/e7c22695a5fddac97213b571affebba9afb17345); original branch `ws/T3.1-data-progress`.

Snapshot: `cartes/runs/42521602822/jobs.json` and `cartes/runs/42521602822/logs/`.

### Job 128856090244

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T20:43:56Z, completed 2026-11-08T20:44:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128856090487

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T20:43:56Z, completed 2026-11-08T20:44:33Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42523200582

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T21:03:08Z. Last update: 2026-11-08T21:03:56Z. Latest attempt: 1.

Head: [`6944d4a3cc1f2ae509873eb44648ba845be7286b`](https://github.com/pu-shd/celeste-archive/commit/6944d4a3cc1f2ae509873eb44648ba845be7286b); original branch `ws/T3.1-no-realsky`.

Snapshot: `cartes/runs/42523200582/jobs.json` and `cartes/runs/42523200582/logs/`.

### Job 128860997037

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T21:03:11Z, completed 2026-11-08T21:03:55Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128860997249

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T21:03:11Z, completed 2026-11-08T21:03:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42527257983

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T21:51:13Z. Last update: 2026-11-08T21:52:04Z. Latest attempt: 1.

Head: [`707ed5dac548bcb82e0c67287c26fb82a2f724eb`](https://github.com/pu-shd/celeste-archive/commit/707ed5dac548bcb82e0c67287c26fb82a2f724eb); original branch `ws/T4.1-kernel-inputs`.

Snapshot: `cartes/runs/42527257983/jobs.json` and `cartes/runs/42527257983/logs/`.

### Job 128873501538

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T21:51:16Z, completed 2026-11-08T21:51:46Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128873501717

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T21:51:17Z, completed 2026-11-08T21:52:03Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42527980777

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T22:00:14Z. Last update: 2026-11-08T22:01:16Z. Latest attempt: 1.

Head: [`d07f68b112c9a46a4d004545f1f94a8d5626f016`](https://github.com/pu-shd/celeste-archive/commit/d07f68b112c9a46a4d004545f1f94a8d5626f016); original branch `ws/T4.1-calceph-lock`.

Snapshot: `cartes/runs/42527980777/jobs.json` and `cartes/runs/42527980777/logs/`.

### Job 128875732576

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T22:00:18Z, completed 2026-11-08T22:01:16Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128875732836

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T22:00:17Z, completed 2026-11-08T22:00:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42529235121

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T22:14:23Z. Last update: 2026-11-08T22:15:20Z. Latest attempt: 1.

Head: [`49b4ff427f2b47bf124c432d3afc1c2a7c53180a`](https://github.com/pu-shd/celeste-archive/commit/49b4ff427f2b47bf124c432d3afc1c2a7c53180a); original branch `ws/T4.1-calceph-lock`.

Snapshot: `cartes/runs/42529235121/jobs.json` and `cartes/runs/42529235121/logs/`.

### Job 128879515940

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T22:14:27Z, completed 2026-11-08T22:15:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128879516119

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T22:14:27Z, completed 2026-11-08T22:15:19Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42530556596

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T22:30:21Z. Last update: 2026-11-08T22:31:21Z. Latest attempt: 1.

Head: [`134af56e578c448f178f56be512d728289d06e84`](https://github.com/pu-shd/celeste-archive/commit/134af56e578c448f178f56be512d728289d06e84); original branch `ws/T5.1-sort-vectors`.

Snapshot: `cartes/runs/42530556596/jobs.json` and `cartes/runs/42530556596/logs/`.

### Job 128883602389

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T22:30:25Z, completed 2026-11-08T22:31:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128883602596

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T22:30:24Z, completed 2026-11-08T22:30:59Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42532218675

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T22:50:24Z. Last update: 2026-11-08T22:51:18Z. Latest attempt: 1.

Head: [`7b00d0b4a3e7b7f51fe71a86bac0b439aa627e22`](https://github.com/pu-shd/celeste-archive/commit/7b00d0b4a3e7b7f51fe71a86bac0b439aa627e22); original branch `ws/T5.1-sort-vectors`.

Snapshot: `cartes/runs/42532218675/jobs.json` and `cartes/runs/42532218675/logs/`.

### Job 128888689627

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T22:50:27Z, completed 2026-11-08T22:51:08Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128888689789

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T22:50:27Z, completed 2026-11-08T22:51:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42533952888

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T23:11:23Z. Last update: 2026-11-08T23:12:24Z. Latest attempt: 1.

Head: [`ac5dc68b912b256e4bb0cb2ee8d36f1f77340e80`](https://github.com/pu-shd/celeste-archive/commit/ac5dc68b912b256e4bb0cb2ee8d36f1f77340e80); original branch `ws/T5.1-sort-vectors`.

Snapshot: `cartes/runs/42533952888/jobs.json` and `cartes/runs/42533952888/logs/`.

### Job 128894009866

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T23:11:27Z, completed 2026-11-08T23:12:23Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128894010129

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T23:11:27Z, completed 2026-11-08T23:12:06Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42536365065

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T23:41:21Z. Last update: 2026-11-08T23:42:32Z. Latest attempt: 1.

Head: [`ce90dfad30ef79f8cdab33e48df7048b39479866`](https://github.com/pu-shd/celeste-archive/commit/ce90dfad30ef79f8cdab33e48df7048b39479866); original branch `ws/T4.2-fitted-data`.

Snapshot: `cartes/runs/42536365065/jobs.json` and `cartes/runs/42536365065/logs/`.

### Job 128901438233

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T23:41:24Z, completed 2026-11-08T23:42:02Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128901438415

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T23:41:24Z, completed 2026-11-08T23:42:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42537532623

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-08T23:56:06Z. Last update: 2026-11-08T23:57:16Z. Latest attempt: 1.

Head: [`fecfc2cc8201e1cdb395d3dd994dc3f482226649`](https://github.com/pu-shd/celeste-archive/commit/fecfc2cc8201e1cdb395d3dd994dc3f482226649); original branch `ws/T4-T6-progress`.

Snapshot: `cartes/runs/42537532623/jobs.json` and `cartes/runs/42537532623/logs/`.

### Job 128905041648

lint-and-test; status `completed`, conclusion **success**; started 2026-11-08T23:56:09Z, completed 2026-11-08T23:56:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128905041788

validate-inputs; status `completed`, conclusion **success**; started 2026-11-08T23:56:09Z, completed 2026-11-08T23:57:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42538137114

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T00:03:40Z. Last update: 2026-11-09T00:06:08Z. Latest attempt: 1.

Head: [`e4132255564a9cb6a94956c578f7b56eee9a7010`](https://github.com/pu-shd/celeste-archive/commit/e4132255564a9cb6a94956c578f7b56eee9a7010); original branch `ws/T4.2-native-fit`.

Snapshot: `cartes/runs/42538137114/jobs.json` and `cartes/runs/42538137114/logs/`.

### Job 128906912164

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T00:03:43Z, completed 2026-11-09T00:06:08Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128906912358

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T00:03:43Z, completed 2026-11-09T00:04:23Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42539163340

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T00:15:09Z. Last update: 2026-11-09T00:16:11Z. Latest attempt: 1.

Head: [`91aec674a81447cbfd648e14419c75741f7a16b2`](https://github.com/pu-shd/celeste-archive/commit/91aec674a81447cbfd648e14419c75741f7a16b2); original branch `ws/T8.1-interpretation-memo`.

Snapshot: `cartes/runs/42539163340/jobs.json` and `cartes/runs/42539163340/logs/`.

### Job 128910030076

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T00:15:12Z, completed 2026-11-09T00:15:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128910030319

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T00:15:13Z, completed 2026-11-09T00:16:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42540710316

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T00:32:08Z. Last update: 2026-11-09T00:34:36Z. Latest attempt: 1.

Head: [`98a67bd0db8d0791e21af6acc35af2a57373334b`](https://github.com/pu-shd/celeste-archive/commit/98a67bd0db8d0791e21af6acc35af2a57373334b); original branch `ws/T4.2-native-fit`.

Snapshot: `cartes/runs/42540710316/jobs.json` and `cartes/runs/42540710316/logs/`.

### Job 128914750434

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T00:32:12Z, completed 2026-11-09T00:32:55Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128914750682

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T00:32:11Z, completed 2026-11-09T00:34:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42544732268

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T01:16:54Z. Last update: 2026-11-09T01:19:04Z. Latest attempt: 1.

Head: [`d53033802df0093de844774c45078d38685f2e2d`](https://github.com/pu-shd/celeste-archive/commit/d53033802df0093de844774c45078d38685f2e2d); original branch `ws/T4.2-native-fit`.

Snapshot: `cartes/runs/42544732268/jobs.json` and `cartes/runs/42544732268/logs/`.

### Job 128927144290

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T01:16:57Z, completed 2026-11-09T01:17:39Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128927144508

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T01:16:57Z, completed 2026-11-09T01:19:03Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42546575427

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T01:37:51Z. Last update: 2026-11-09T01:39:53Z. Latest attempt: 1.

Head: [`d3362d51db0431aa28f1c95f281b3e151d0d2d2e`](https://github.com/pu-shd/celeste-archive/commit/d3362d51db0431aa28f1c95f281b3e151d0d2d2e); original branch `ws/T5.2-clean-sort`.

Snapshot: `cartes/runs/42546575427/jobs.json` and `cartes/runs/42546575427/logs/`.

### Job 128932752580

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T01:37:55Z, completed 2026-11-09T01:39:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128932752850

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T01:37:55Z, completed 2026-11-09T01:38:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42546806409

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T01:40:29Z. Last update: 2026-11-09T01:42:11Z. Latest attempt: 1.

Head: [`8f5546eb787b69abc88c4d6fbf9c466f39a16690`](https://github.com/pu-shd/celeste-archive/commit/8f5546eb787b69abc88c4d6fbf9c466f39a16690); original branch `ws/T5.2-clean-sort`.

Snapshot: `cartes/runs/42546806409/jobs.json` and `cartes/runs/42546806409/logs/`.

### Job 128933450938

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T01:40:32Z, completed 2026-11-09T01:42:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128933451122

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T01:40:32Z, completed 2026-11-09T01:41:11Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42547780347

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **cancelled**.

Created: 2026-11-09T01:51:52Z. Last update: 2026-11-09T01:52:55Z. Latest attempt: 1.

Head: [`c609f060fb809143ae22f0b36be83980bfd300b0`](https://github.com/pu-shd/celeste-archive/commit/c609f060fb809143ae22f0b36be83980bfd300b0); original branch `ws/T4.3-no-plan404-native`.

Snapshot: `cartes/runs/42547780347/jobs.json` and `cartes/runs/42547780347/logs/`.

### Job 128936425848

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T01:51:56Z, completed 2026-11-09T01:52:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128936426150

validate-inputs; status `completed`, conclusion **cancelled**; started 2026-11-09T01:51:56Z, completed 2026-11-09T01:52:54Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | cancelled |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42547846130

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T01:52:39Z. Last update: 2026-11-09T01:55:09Z. Latest attempt: 1.

Head: [`5d88d19755778d0c78d98b9ec502f7e51afbd994`](https://github.com/pu-shd/celeste-archive/commit/5d88d19755778d0c78d98b9ec502f7e51afbd994); original branch `ws/T4.3-no-plan404-native`.

Snapshot: `cartes/runs/42547846130/jobs.json` and `cartes/runs/42547846130/logs/`.

### Job 128936687806

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T01:52:57Z, completed 2026-11-09T01:53:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128936688066

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T01:52:58Z, completed 2026-11-09T01:55:08Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42548309284

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T01:58:05Z. Last update: 2026-11-09T02:00:17Z. Latest attempt: 1.

Head: [`d19b3b7a893c1ce115bfd77992ba543717c485af`](https://github.com/pu-shd/celeste-archive/commit/d19b3b7a893c1ce115bfd77992ba543717c485af); original branch `ws/T7.1-sqlite-only`.

Snapshot: `cartes/runs/42548309284/jobs.json` and `cartes/runs/42548309284/logs/`.

### Job 128938029124

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T01:58:08Z, completed 2026-11-09T02:00:16Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128938029494

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T01:58:08Z, completed 2026-11-09T01:58:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42548947279

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T02:05:08Z. Last update: 2026-11-09T02:07:36Z. Latest attempt: 1.

Head: [`b9b6a596ed91cefb8b8c2023ac6c63850c3cf59b`](https://github.com/pu-shd/celeste-archive/commit/b9b6a596ed91cefb8b8c2023ac6c63850c3cf59b); original branch `ws/T7.1-sqlite-only`.

Snapshot: `cartes/runs/42548947279/jobs.json` and `cartes/runs/42548947279/logs/`.

### Job 128939982272

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T02:05:11Z, completed 2026-11-09T02:05:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128939982493

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T02:05:11Z, completed 2026-11-09T02:07:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42549221633

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T02:08:06Z. Last update: 2026-11-09T02:10:03Z. Latest attempt: 1.

Head: [`8a69a06b4087dc5ef135a3cb569d974aac051665`](https://github.com/pu-shd/celeste-archive/commit/8a69a06b4087dc5ef135a3cb569d974aac051665); original branch `ws/T8.1-native-pin`.

Snapshot: `cartes/runs/42549221633/jobs.json` and `cartes/runs/42549221633/logs/`.

### Job 128940819198

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T02:08:09Z, completed 2026-11-09T02:08:44Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128940819588

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T02:08:10Z, completed 2026-11-09T02:10:02Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42549721887

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T02:13:27Z. Last update: 2026-11-09T02:16:18Z. Latest attempt: 1.

Head: [`7ebb0c7b91dedd0f8861738179b9f1bed3bb5ee7`](https://github.com/pu-shd/celeste-archive/commit/7ebb0c7b91dedd0f8861738179b9f1bed3bb5ee7); original branch `ws/T8.1-native-pin`.

Snapshot: `cartes/runs/42549721887/jobs.json` and `cartes/runs/42549721887/logs/`.

### Job 128942351506

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T02:13:30Z, completed 2026-11-09T02:16:17Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128942351715

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T02:13:31Z, completed 2026-11-09T02:14:06Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42550224627

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-09T02:18:45Z. Last update: 2026-11-09T02:19:31Z. Latest attempt: 1.

Head: [`829dd3248d97831ee79339720a1f91f473fd3e59`](https://github.com/pu-shd/celeste-archive/commit/829dd3248d97831ee79339720a1f91f473fd3e59); original branch `ws/T6.1-runtime-progress`.

Snapshot: `cartes/runs/42550224627/jobs.json` and `cartes/runs/42550224627/logs/`.

### Job 128943914185

validate-inputs; status `completed`, conclusion **failure**; started 2026-11-09T02:18:49Z, completed 2026-11-09T02:19:00Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | failure |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128943914456

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T02:18:49Z, completed 2026-11-09T02:19:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42550432865

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T02:20:58Z. Last update: 2026-11-09T02:22:55Z. Latest attempt: 1.

Head: [`9d8d304d4b1e3f1e03eaa026e30655cc68d4f3be`](https://github.com/pu-shd/celeste-archive/commit/9d8d304d4b1e3f1e03eaa026e30655cc68d4f3be); original branch `ws/T9.2-synedit-notice`.

Snapshot: `cartes/runs/42550432865/jobs.json` and `cartes/runs/42550432865/logs/`.

### Job 128944557729

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T02:21:02Z, completed 2026-11-09T02:21:32Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128944557960

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T02:21:01Z, completed 2026-11-09T02:22:55Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42551288882

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T02:30:10Z. Last update: 2026-11-09T02:33:05Z. Latest attempt: 1.

Head: [`8fd843330d2ff20d53713f76f2160d14bcd2a6cb`](https://github.com/pu-shd/celeste-archive/commit/8fd843330d2ff20d53713f76f2160d14bcd2a6cb); original branch `ws/T6.1-runtime-progress`.

Snapshot: `cartes/runs/42551288882/jobs.json` and `cartes/runs/42551288882/logs/`.

### Job 128947239233

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T02:30:13Z, completed 2026-11-09T02:33:04Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128947239602

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T02:30:14Z, completed 2026-11-09T02:30:59Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42552265135

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T02:40:56Z. Last update: 2026-11-09T02:42:53Z. Latest attempt: 1.

Head: [`45a581eac6b742c3f9271edc41c9151e754201d4`](https://github.com/pu-shd/celeste-archive/commit/45a581eac6b742c3f9271edc41c9151e754201d4); original branch `ws/T8.3-vector-math`.

Snapshot: `cartes/runs/42552265135/jobs.json` and `cartes/runs/42552265135/logs/`.

### Job 128950235389

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T02:41:00Z, completed 2026-11-09T02:41:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128950236018

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T02:41:00Z, completed 2026-11-09T02:42:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42557644799

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T03:40:01Z. Last update: 2026-11-09T03:42:25Z. Latest attempt: 1.

Head: [`5455c591e441286b7bdbacc234a974cc42b30e0f`](https://github.com/pu-shd/celeste-archive/commit/5455c591e441286b7bdbacc234a974cc42b30e0f); original branch `ws/T9.1-pascal-script-credit`.

Snapshot: `cartes/runs/42557644799/jobs.json` and `cartes/runs/42557644799/logs/`.

### Job 128966839559

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T03:40:04Z, completed 2026-11-09T03:40:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128966839813

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T03:40:04Z, completed 2026-11-09T03:42:24Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42559344544

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T04:00:01Z. Last update: 2026-11-09T04:01:53Z. Latest attempt: 1.

Head: [`204e2b9ea6ce2ad8b92f10ecffd0ae2c86c714df`](https://github.com/pu-shd/celeste-archive/commit/204e2b9ea6ce2ad8b92f10ecffd0ae2c86c714df); original branch `ws/T6.1-native-edit-vectors`.

Snapshot: `cartes/runs/42559344544/jobs.json` and `cartes/runs/42559344544/logs/`.

### Job 128972120336

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T04:00:04Z, completed 2026-11-09T04:01:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128972120556

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T04:00:05Z, completed 2026-11-09T04:00:47Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42561132081

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T04:18:57Z. Last update: 2026-11-09T04:21:07Z. Latest attempt: 1.

Head: [`3dbf788b2157a501e90457fb6f3fa3aec8dffc5f`](https://github.com/pu-shd/celeste-archive/commit/3dbf788b2157a501e90457fb6f3fa3aec8dffc5f); original branch `ws/T8.4-small-origins`.

Snapshot: `cartes/runs/42561132081/jobs.json` and `cartes/runs/42561132081/logs/`.

### Job 128977573351

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T04:19:00Z, completed 2026-11-09T04:21:06Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128977573648

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T04:19:00Z, completed 2026-11-09T04:19:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42563394425

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T04:43:48Z. Last update: 2026-11-09T04:45:25Z. Latest attempt: 1.

Head: [`b7168c0f9fc08ae9bbe5653cbc55f87de1ea7111`](https://github.com/pu-shd/celeste-archive/commit/b7168c0f9fc08ae9bbe5653cbc55f87de1ea7111); original branch `ws/T6.2-catoedits-native`.

Snapshot: `cartes/runs/42563394425/jobs.json` and `cartes/runs/42563394425/logs/`.

### Job 128984536441

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T04:43:51Z, completed 2026-11-09T04:44:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 128984536668

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T04:43:51Z, completed 2026-11-09T04:45:24Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42568866735

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T05:42:47Z. Last update: 2026-11-09T05:45:06Z. Latest attempt: 1.

Head: [`666d311e2f5631f8bfade866c72f2c72839b76de`](https://github.com/pu-shd/celeste-archive/commit/666d311e2f5631f8bfade866c72f2c72839b76de); original branch `ws/T11.1-source-openssl`.

Snapshot: `cartes/runs/42568866735/jobs.json` and `cartes/runs/42568866735/logs/`.

### Job 129001367427

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T05:42:51Z, completed 2026-11-09T05:45:06Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129001367648

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T05:42:50Z, completed 2026-11-09T05:43:27Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42571524527

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T06:11:18Z. Last update: 2026-11-09T06:13:33Z. Latest attempt: 1.

Head: [`db95a7614ea7c3bddf1b22a60dd132f52607bce0`](https://github.com/pu-shd/celeste-archive/commit/db95a7614ea7c3bddf1b22a60dd132f52607bce0); original branch `ws/T11.1-source-openssl`.

Snapshot: `cartes/runs/42571524527/jobs.json` and `cartes/runs/42571524527/logs/`.

### Job 129009751710

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T06:11:21Z, completed 2026-11-09T06:13:32Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129009751929

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T06:11:21Z, completed 2026-11-09T06:11:59Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42573309054

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T06:29:13Z. Last update: 2026-11-09T06:31:24Z. Latest attempt: 1.

Head: [`97428ec0491de9163fce3629eaac1e6af6ccdde9`](https://github.com/pu-shd/celeste-archive/commit/97428ec0491de9163fce3629eaac1e6af6ccdde9); original branch `ws/T11.1-source-openssl`.

Snapshot: `cartes/runs/42573309054/jobs.json` and `cartes/runs/42573309054/logs/`.

### Job 129015394247

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T06:29:16Z, completed 2026-11-09T06:30:00Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129015394515

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T06:29:17Z, completed 2026-11-09T06:31:23Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42573603089

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T06:31:56Z. Last update: 2026-11-09T06:33:53Z. Latest attempt: 1.

Head: [`326624f4b3566f413bda6703de656fb8f86dd40a`](https://github.com/pu-shd/celeste-archive/commit/326624f4b3566f413bda6703de656fb8f86dd40a); original branch `ws/progress-W10-W11`.

Snapshot: `cartes/runs/42573603089/jobs.json` and `cartes/runs/42573603089/logs/`.

### Job 129016281641

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T06:32:00Z, completed 2026-11-09T06:32:47Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129016282141

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T06:32:00Z, completed 2026-11-09T06:33:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42574268923

Workflow: **upstream-check**. Event: `schedule`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-09T06:38:20Z. Last update: 2026-11-09T06:38:53Z. Latest attempt: 1.

Head: [`4dc62e1248cb0fcfda87593ce4c00588f278eff7`](https://github.com/pu-shd/celeste-archive/commit/4dc62e1248cb0fcfda87593ce4c00588f278eff7); original branch `main`.

Snapshot: `cartes/runs/42574268923/jobs.json` and `cartes/runs/42574268923/logs/`.

### Job 129018346507

check; status `completed`, conclusion **success**; started 2026-11-09T06:38:23Z, completed 2026-11-09T06:38:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Compare lock with upstream tags | completed | success |
| Run actions/upload-artifact&#64;cf430e030ddbb5b0abf93d22962f4752f3646cd9 | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129018455534

propose; status `completed`, conclusion **failure**; started 2026-11-09T06:38:44Z, completed 2026-11-09T06:38:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run actions/download-artifact&#64;9000827ccba6bdab643e8b6fd33ac0654aef8333 | completed | success |
| Open pull request | completed | failure |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42575066048

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T06:45:56Z. Last update: 2026-11-09T06:48:20Z. Latest attempt: 1.

Head: [`d0f7adee2f8e42c8a002e95c6702d203303834d0`](https://github.com/pu-shd/celeste-archive/commit/d0f7adee2f8e42c8a002e95c6702d203303834d0); original branch `ws/T11.1-source-openssl`.

Snapshot: `cartes/runs/42575066048/jobs.json` and `cartes/runs/42575066048/logs/`.

### Job 129020817208

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T06:46:00Z, completed 2026-11-09T06:46:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129020817458

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T06:45:59Z, completed 2026-11-09T06:48:20Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42575235258

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T06:47:36Z. Last update: 2026-11-09T06:49:33Z. Latest attempt: 1.

Head: [`7de1f534de0dda1838b97080ba4a5096eee8ac95`](https://github.com/pu-shd/celeste-archive/commit/7de1f534de0dda1838b97080ba4a5096eee8ac95); original branch `ws/T10.1-data-provenance`.

Snapshot: `cartes/runs/42575235258/jobs.json` and `cartes/runs/42575235258/logs/`.

### Job 129021351231

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T06:47:40Z, completed 2026-11-09T06:48:20Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129021351530

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T06:47:40Z, completed 2026-11-09T06:49:32Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42577236691

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T07:06:57Z. Last update: 2026-11-09T07:09:20Z. Latest attempt: 1.

Head: [`24c7aab3c64daf28f540655d59038abc787eb473`](https://github.com/pu-shd/celeste-archive/commit/24c7aab3c64daf28f540655d59038abc787eb473); original branch `ws/T10.1-data-provenance`.

Snapshot: `cartes/runs/42577236691/jobs.json` and `cartes/runs/42577236691/logs/`.

### Job 129027593530

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T07:07:01Z, completed 2026-11-09T07:09:20Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129027593779

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T07:07:01Z, completed 2026-11-09T07:07:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42581192675

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T07:44:13Z. Last update: 2026-11-09T07:47:15Z. Latest attempt: 1.

Head: [`1aa3cedc22ac5c0e62954073ba62e571227593a6`](https://github.com/pu-shd/celeste-archive/commit/1aa3cedc22ac5c0e62954073ba62e571227593a6); original branch `ws/T11.2-source-xplanet`.

Snapshot: `cartes/runs/42581192675/jobs.json` and `cartes/runs/42581192675/logs/`.

### Job 129040057813

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T07:44:16Z, completed 2026-11-09T07:47:14Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129040058119

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T07:44:17Z, completed 2026-11-09T07:45:01Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42586227214

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T08:28:44Z. Last update: 2026-11-09T08:31:07Z. Latest attempt: 1.

Head: [`646e10ee812dd4ad6849f5dc6c2bfd68b8c7a911`](https://github.com/pu-shd/celeste-archive/commit/646e10ee812dd4ad6849f5dc6c2bfd68b8c7a911); original branch `ws/T11.2-source-xplanet`.

Snapshot: `cartes/runs/42586227214/jobs.json` and `cartes/runs/42586227214/logs/`.

### Job 129056608265

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T08:28:47Z, completed 2026-11-09T08:31:07Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129056608732

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T08:28:48Z, completed 2026-11-09T08:29:27Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42589554859

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T08:56:13Z. Last update: 2026-11-09T08:58:39Z. Latest attempt: 1.

Head: [`5a08fc2316b1f49771103f76a673f4f59fc93a16`](https://github.com/pu-shd/celeste-archive/commit/5a08fc2316b1f49771103f76a673f4f59fc93a16); original branch `ws/T11.2-source-xplanet`.

Snapshot: `cartes/runs/42589554859/jobs.json` and `cartes/runs/42589554859/logs/`.

### Job 129067536131

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T08:56:16Z, completed 2026-11-09T08:56:57Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129067536768

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T08:56:16Z, completed 2026-11-09T08:58:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42592255405

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T09:17:26Z. Last update: 2026-11-09T09:19:54Z. Latest attempt: 1.

Head: [`c396f67f1459ef38cdaecda29d4cad2d6d4c06e3`](https://github.com/pu-shd/celeste-archive/commit/c396f67f1459ef38cdaecda29d4cad2d6d4c06e3); original branch `ws/T11.2-source-xplanet`.

Snapshot: `cartes/runs/42592255405/jobs.json` and `cartes/runs/42592255405/logs/`.

### Job 129076433486

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T09:17:29Z, completed 2026-11-09T09:18:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129076433649

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T09:17:30Z, completed 2026-11-09T09:19:54Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42595234441

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T09:40:36Z. Last update: 2026-11-09T09:42:45Z. Latest attempt: 1.

Head: [`55cba3692ab58bf5f17b00e68c3e1fbc01929d43`](https://github.com/pu-shd/celeste-archive/commit/55cba3692ab58bf5f17b00e68c3e1fbc01929d43); original branch `ws/T10.7-progress`.

Snapshot: `cartes/runs/42595234441/jobs.json` and `cartes/runs/42595234441/logs/`.

### Job 129086145891

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T09:40:39Z, completed 2026-11-09T09:41:19Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129086146016

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T09:40:40Z, completed 2026-11-09T09:42:44Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42596543842

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T09:51:09Z. Last update: 2026-11-09T10:02:49Z. Latest attempt: 2.

Head: [`a6ada97a647cab1fae3f7e2ac973d48824580b7d`](https://github.com/pu-shd/celeste-archive/commit/a6ada97a647cab1fae3f7e2ac973d48824580b7d); original branch `ws/T11.2-source-xplanet`.

Snapshot: `cartes/runs/42596543842/jobs.json` and `cartes/runs/42596543842/logs/`.

### Job 129090450351

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T09:51:13Z, completed 2026-11-09T09:51:56Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129090450823

validate-inputs; status `completed`, conclusion **failure**; started 2026-11-09T09:51:13Z, completed 2026-11-09T09:55:29Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | failure |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129093614520

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T09:59:05Z, completed 2026-11-09T10:02:48Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129093616675

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T09:51:13Z, completed 2026-11-09T09:51:56Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

Earlier attempt 1: `run-42596543842-attempt-1.zip`, SHA256 `567282fd65ff8266068f44141c234417d07eacbb6c99d88b4a50ad8fccb8503c`, retained as an original ZIP on archive issue #61.

## Run 42599132343

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T10:12:05Z. Last update: 2026-11-09T10:15:39Z. Latest attempt: 1.

Head: [`cb3fb6ece1d1bee24cc7b6cc139603d9757c990b`](https://github.com/pu-shd/celeste-archive/commit/cb3fb6ece1d1bee24cc7b6cc139603d9757c990b); original branch `ws/T11.2-source-xplanet`.

Snapshot: `cartes/runs/42599132343/jobs.json` and `cartes/runs/42599132343/logs/`.

### Job 129098985958

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T10:12:10Z, completed 2026-11-09T10:12:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129098986144

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T10:12:10Z, completed 2026-11-09T10:15:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42600535784

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T10:23:31Z. Last update: 2026-11-09T10:26:28Z. Latest attempt: 1.

Head: [`fa869aee4ba8b3ef2f18923088e865848b771e43`](https://github.com/pu-shd/celeste-archive/commit/fa869aee4ba8b3ef2f18923088e865848b771e43); original branch `ws/T10.2-earth-maps`.

Snapshot: `cartes/runs/42600535784/jobs.json` and `cartes/runs/42600535784/logs/`.

### Job 129103591848

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T10:23:36Z, completed 2026-11-09T10:24:14Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129103592141

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T10:23:36Z, completed 2026-11-09T10:26:27Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42602295032

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T10:38:21Z. Last update: 2026-11-09T10:41:11Z. Latest attempt: 1.

Head: [`de8c734ef1d1af95bc9f448bb72a253b0b7b2179`](https://github.com/pu-shd/celeste-archive/commit/de8c734ef1d1af95bc9f448bb72a253b0b7b2179); original branch `ws/T10.2-earth-maps`.

Snapshot: `cartes/runs/42602295032/jobs.json` and `cartes/runs/42602295032/logs/`.

### Job 129109485389

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T10:38:26Z, completed 2026-11-09T10:39:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129109485893

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T10:38:26Z, completed 2026-11-09T10:41:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42602305307

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T10:38:26Z. Last update: 2026-11-09T10:41:54Z. Latest attempt: 1.

Head: [`de8c734ef1d1af95bc9f448bb72a253b0b7b2179`](https://github.com/pu-shd/celeste-archive/commit/de8c734ef1d1af95bc9f448bb72a253b0b7b2179); original branch `ws/T10.2-earth-maps`.

Snapshot: `cartes/runs/42602305307/jobs.json` and `cartes/runs/42602305307/logs/`.

### Job 129109508559

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T10:38:29Z, completed 2026-11-09T10:39:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129109509110

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T10:38:29Z, completed 2026-11-09T10:41:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42602350518

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-09T10:38:44Z. Last update: 2026-11-09T10:39:32Z. Latest attempt: 1.

Head: [`cb3fb6ece1d1bee24cc7b6cc139603d9757c990b`](https://github.com/pu-shd/celeste-archive/commit/cb3fb6ece1d1bee24cc7b6cc139603d9757c990b); original branch `ws/T11.2-source-xplanet`.

Snapshot: `cartes/runs/42602350518/jobs.json` and `cartes/runs/42602350518/logs/`.

### Job 129109654596

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T10:38:48Z, completed 2026-11-09T10:39:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129109654885

validate-inputs; status `completed`, conclusion **failure**; started 2026-11-09T10:38:48Z, completed 2026-11-09T10:39:00Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | failure |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42603427889

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T10:45:32Z. Last update: 2026-11-09T10:48:42Z. Latest attempt: 1.

Head: [`fa869aee4ba8b3ef2f18923088e865848b771e43`](https://github.com/pu-shd/celeste-archive/commit/fa869aee4ba8b3ef2f18923088e865848b771e43); original branch `ws/T10.2-earth-maps`.

Snapshot: `cartes/runs/42603427889/jobs.json` and `cartes/runs/42603427889/logs/`.

### Job 129113198146

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T10:45:35Z, completed 2026-11-09T10:46:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129113198578

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T10:45:35Z, completed 2026-11-09T10:48:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42603705937

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T10:47:07Z. Last update: 2026-11-09T10:50:39Z. Latest attempt: 1.

Head: [`977d72604ff83220d8f7a8c7b0e227ec87fd1065`](https://github.com/pu-shd/celeste-archive/commit/977d72604ff83220d8f7a8c7b0e227ec87fd1065); original branch `ws/T10.5-constellation-figures`.

Snapshot: `cartes/runs/42603705937/jobs.json` and `cartes/runs/42603705937/logs/`.

### Job 129114110418

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T10:47:10Z, completed 2026-11-09T10:50:39Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129114111007

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T10:47:10Z, completed 2026-11-09T10:47:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42605048072

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **cancelled**.

Created: 2026-11-09T10:57:09Z. Last update: 2026-11-09T11:00:13Z. Latest attempt: 1.

Head: [`f109ec7edacf09b9e4fb28fca6eee0ba5dc9e669`](https://github.com/pu-shd/celeste-archive/commit/f109ec7edacf09b9e4fb28fca6eee0ba5dc9e669); original branch `ws/T12.6-owner-deferral`.

Snapshot: `cartes/runs/42605048072/jobs.json` and `cartes/runs/42605048072/logs/`.

### Job 129118761462

validate-inputs; status `completed`, conclusion **cancelled**; started 2026-11-09T10:57:13Z, completed 2026-11-09T11:00:12Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | cancelled |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129118761827

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T10:57:13Z, completed 2026-11-09T10:57:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42605404061

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T10:59:58Z. Last update: 2026-11-09T11:02:46Z. Latest attempt: 1.

Head: [`a84a3e3b66cebc03062abe9cba5aebc56a70b5e9`](https://github.com/pu-shd/celeste-archive/commit/a84a3e3b66cebc03062abe9cba5aebc56a70b5e9); original branch `ws/T12.6-owner-deferral`.

Snapshot: `cartes/runs/42605404061/jobs.json` and `cartes/runs/42605404061/logs/`.

### Job 129120029385

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:00:03Z, completed 2026-11-09T11:02:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129120029623

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:00:03Z, completed 2026-11-09T11:00:46Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42605414511

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:00:03Z. Last update: 2026-11-09T11:03:42Z. Latest attempt: 1.

Head: [`a84a3e3b66cebc03062abe9cba5aebc56a70b5e9`](https://github.com/pu-shd/celeste-archive/commit/a84a3e3b66cebc03062abe9cba5aebc56a70b5e9); original branch `ws/T12.6-owner-deferral`.

Snapshot: `cartes/runs/42605414511/jobs.json` and `cartes/runs/42605414511/logs/`.

### Job 129120138690

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:00:16Z, completed 2026-11-09T11:03:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129120138952

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:00:16Z, completed 2026-11-09T11:00:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42607299595

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:13:36Z. Last update: 2026-11-09T11:16:47Z. Latest attempt: 1.

Head: [`916844ce777cf8602d37bcacc449221cd69d0ba8`](https://github.com/pu-shd/celeste-archive/commit/916844ce777cf8602d37bcacc449221cd69d0ba8); original branch `ws/T10.5-constellation-figures`.

Snapshot: `cartes/runs/42607299595/jobs.json` and `cartes/runs/42607299595/logs/`.

### Job 129126415434

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:13:39Z, completed 2026-11-09T11:14:20Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129126415814

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:13:40Z, completed 2026-11-09T11:16:46Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42607314609

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:13:42Z. Last update: 2026-11-09T11:16:22Z. Latest attempt: 1.

Head: [`916844ce777cf8602d37bcacc449221cd69d0ba8`](https://github.com/pu-shd/celeste-archive/commit/916844ce777cf8602d37bcacc449221cd69d0ba8); original branch `ws/T10.5-constellation-figures`.

Snapshot: `cartes/runs/42607314609/jobs.json` and `cartes/runs/42607314609/logs/`.

### Job 129126466478

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:13:46Z, completed 2026-11-09T11:16:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129126466747

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:13:46Z, completed 2026-11-09T11:14:27Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42607896335

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:17:53Z. Last update: 2026-11-09T11:20:10Z. Latest attempt: 1.

Head: [`6bcfb10072339638b5ef9b7ac38326b93f9838df`](https://github.com/pu-shd/celeste-archive/commit/6bcfb10072339638b5ef9b7ac38326b93f9838df); original branch `ws/T10.6-variable-data`.

Snapshot: `cartes/runs/42607896335/jobs.json` and `cartes/runs/42607896335/logs/`.

### Job 129128429961

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:17:57Z, completed 2026-11-09T11:20:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129128430726

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:17:57Z, completed 2026-11-09T11:18:39Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42608192718

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:20:04Z. Last update: 2026-11-09T11:22:55Z. Latest attempt: 1.

Head: [`57cd36c5deb177032b645d4634d8fd5d60e21878`](https://github.com/pu-shd/celeste-archive/commit/57cd36c5deb177032b645d4634d8fd5d60e21878); original branch `ws/T13.3-complete-source`.

Snapshot: `cartes/runs/42608192718/jobs.json` and `cartes/runs/42608192718/logs/`.

### Job 129129458799

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:20:08Z, completed 2026-11-09T11:20:54Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129129459239

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:20:09Z, completed 2026-11-09T11:22:54Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42608196710

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:20:05Z. Last update: 2026-11-09T11:23:02Z. Latest attempt: 1.

Head: [`57cd36c5deb177032b645d4634d8fd5d60e21878`](https://github.com/pu-shd/celeste-archive/commit/57cd36c5deb177032b645d4634d8fd5d60e21878); original branch `ws/T13.3-complete-source`.

Snapshot: `cartes/runs/42608196710/jobs.json` and `cartes/runs/42608196710/logs/`.

### Job 129129461491

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:20:09Z, completed 2026-11-09T11:20:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129129461606

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:20:08Z, completed 2026-11-09T11:23:01Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42610632766

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:38:23Z. Last update: 2026-11-09T11:41:44Z. Latest attempt: 1.

Head: [`b7c18eacdad263f14fa5a2366673b01f1c0173da`](https://github.com/pu-shd/celeste-archive/commit/b7c18eacdad263f14fa5a2366673b01f1c0173da); original branch `ws/T10.6-variable-data`.

Snapshot: `cartes/runs/42610632766/jobs.json` and `cartes/runs/42610632766/logs/`.

### Job 129137837900

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:38:27Z, completed 2026-11-09T11:39:02Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129137838185

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:38:27Z, completed 2026-11-09T11:41:43Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42610642380

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:38:27Z. Last update: 2026-11-09T11:41:16Z. Latest attempt: 1.

Head: [`b7c18eacdad263f14fa5a2366673b01f1c0173da`](https://github.com/pu-shd/celeste-archive/commit/b7c18eacdad263f14fa5a2366673b01f1c0173da); original branch `ws/T10.6-variable-data`.

Snapshot: `cartes/runs/42610642380/jobs.json` and `cartes/runs/42610642380/logs/`.

### Job 129137865570

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:38:31Z, completed 2026-11-09T11:41:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129137865998

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:38:31Z, completed 2026-11-09T11:39:29Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42611323672

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:43:50Z. Last update: 2026-11-09T11:46:17Z. Latest attempt: 1.

Head: [`fce42915f145783f186bd75ea9574b332f7c88e4`](https://github.com/pu-shd/celeste-archive/commit/fce42915f145783f186bd75ea9574b332f7c88e4); original branch `ws/T13.3-complete-source`.

Snapshot: `cartes/runs/42611323672/jobs.json` and `cartes/runs/42611323672/logs/`.

### Job 129140199486

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:43:54Z, completed 2026-11-09T11:44:37Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129140199815

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:43:55Z, completed 2026-11-09T11:46:16Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42611333443

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:43:54Z. Last update: 2026-11-09T11:46:42Z. Latest attempt: 1.

Head: [`fce42915f145783f186bd75ea9574b332f7c88e4`](https://github.com/pu-shd/celeste-archive/commit/fce42915f145783f186bd75ea9574b332f7c88e4); original branch `ws/T13.3-complete-source`.

Snapshot: `cartes/runs/42611333443/jobs.json` and `cartes/runs/42611333443/logs/`.

### Job 129140224309

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:43:58Z, completed 2026-11-09T11:44:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129140224644

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:43:58Z, completed 2026-11-09T11:46:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42611424692

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:44:37Z. Last update: 2026-11-09T11:47:23Z. Latest attempt: 1.

Head: [`9f6464c2bfc63ea6d9c3fab6e360069b3f8bd656`](https://github.com/pu-shd/celeste-archive/commit/9f6464c2bfc63ea6d9c3fab6e360069b3f8bd656); original branch `ws/T8.4-remaining-grants`.

Snapshot: `cartes/runs/42611424692/jobs.json` and `cartes/runs/42611424692/logs/`.

### Job 129140540904

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:44:42Z, completed 2026-11-09T11:47:23Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129140541079

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:44:42Z, completed 2026-11-09T11:45:22Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42611427397

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:44:39Z. Last update: 2026-11-09T11:47:58Z. Latest attempt: 1.

Head: [`9f6464c2bfc63ea6d9c3fab6e360069b3f8bd656`](https://github.com/pu-shd/celeste-archive/commit/9f6464c2bfc63ea6d9c3fab6e360069b3f8bd656); original branch `ws/T8.4-remaining-grants`.

Snapshot: `cartes/runs/42611427397/jobs.json` and `cartes/runs/42611427397/logs/`.

### Job 129140543349

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:44:42Z, completed 2026-11-09T11:47:57Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129140543677

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:44:42Z, completed 2026-11-09T11:45:22Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42611518019

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:45:19Z. Last update: 2026-11-09T11:48:48Z. Latest attempt: 1.

Head: [`c52cec2e6773bc59ec274672502a560472d60c3b`](https://github.com/pu-shd/celeste-archive/commit/c52cec2e6773bc59ec274672502a560472d60c3b); original branch `ws/T10.4-gaia-milkyway`.

Snapshot: `cartes/runs/42611518019/jobs.json` and `cartes/runs/42611518019/logs/`.

### Job 129140844990

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:45:23Z, completed 2026-11-09T11:46:03Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129140845401

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:45:23Z, completed 2026-11-09T11:48:47Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42612699929

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:54:34Z. Last update: 2026-11-09T11:56:52Z. Latest attempt: 1.

Head: [`9a7b699466dec3e2402ae9248af88f768dd42bcb`](https://github.com/pu-shd/celeste-archive/commit/9a7b699466dec3e2402ae9248af88f768dd42bcb); original branch `ws/T10.3-planet-textures`.

Snapshot: `cartes/runs/42612699929/jobs.json` and `cartes/runs/42612699929/logs/`.

### Job 129144877043

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:54:39Z, completed 2026-11-09T11:55:26Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129144877448

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:54:39Z, completed 2026-11-09T11:56:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42612702906

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T11:54:35Z. Last update: 2026-11-09T11:57:39Z. Latest attempt: 1.

Head: [`9a7b699466dec3e2402ae9248af88f768dd42bcb`](https://github.com/pu-shd/celeste-archive/commit/9a7b699466dec3e2402ae9248af88f768dd42bcb); original branch `ws/T10.3-planet-textures`.

Snapshot: `cartes/runs/42612702906/jobs.json` and `cartes/runs/42612702906/logs/`.

### Job 129144880706

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T11:54:39Z, completed 2026-11-09T11:57:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129144881126

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T11:54:39Z, completed 2026-11-09T11:55:22Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42614294467

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T12:06:49Z. Last update: 2026-11-09T12:10:16Z. Latest attempt: 1.

Head: [`1157b764ba5e8449537e72c929d23fe6179c63e0`](https://github.com/pu-shd/celeste-archive/commit/1157b764ba5e8449537e72c929d23fe6179c63e0); original branch `ws/T13.3-complete-source`.

Snapshot: `cartes/runs/42614294467/jobs.json` and `cartes/runs/42614294467/logs/`.

### Job 129150214785

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T12:06:54Z, completed 2026-11-09T12:10:16Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129150215419

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T12:06:54Z, completed 2026-11-09T12:07:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42614305369

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T12:06:54Z. Last update: 2026-11-09T12:08:57Z. Latest attempt: 1.

Head: [`1157b764ba5e8449537e72c929d23fe6179c63e0`](https://github.com/pu-shd/celeste-archive/commit/1157b764ba5e8449537e72c929d23fe6179c63e0); original branch `ws/T13.3-complete-source`.

Snapshot: `cartes/runs/42614305369/jobs.json` and `cartes/runs/42614305369/logs/`.

### Job 129150244405

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T12:06:58Z, completed 2026-11-09T12:08:57Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129150244895

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T12:06:58Z, completed 2026-11-09T12:07:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42615964372

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T12:18:51Z. Last update: 2026-11-09T12:21:30Z. Latest attempt: 1.

Head: [`170a943858ab1e324fec095696fd7d9c7f6b44dd`](https://github.com/pu-shd/celeste-archive/commit/170a943858ab1e324fec095696fd7d9c7f6b44dd); original branch `ws/T10.4-gaia-milkyway`.

Snapshot: `cartes/runs/42615964372/jobs.json` and `cartes/runs/42615964372/logs/`.

### Job 129155786461

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T12:18:56Z, completed 2026-11-09T12:21:29Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129155786614

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T12:18:56Z, completed 2026-11-09T12:19:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42615974102

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T12:18:55Z. Last update: 2026-11-09T12:21:09Z. Latest attempt: 1.

Head: [`170a943858ab1e324fec095696fd7d9c7f6b44dd`](https://github.com/pu-shd/celeste-archive/commit/170a943858ab1e324fec095696fd7d9c7f6b44dd); original branch `ws/T10.4-gaia-milkyway`.

Snapshot: `cartes/runs/42615974102/jobs.json` and `cartes/runs/42615974102/logs/`.

### Job 129155811188

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T12:18:59Z, completed 2026-11-09T12:21:08Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129155811490

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T12:18:59Z, completed 2026-11-09T12:19:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42617447990

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T12:29:30Z. Last update: 2026-11-09T12:32:10Z. Latest attempt: 1.

Head: [`f0edd5c07fd2c68cb7d9c3248c048722351a1334`](https://github.com/pu-shd/celeste-archive/commit/f0edd5c07fd2c68cb7d9c3248c048722351a1334); original branch `ws/T10.3-planet-textures`.

Snapshot: `cartes/runs/42617447990/jobs.json` and `cartes/runs/42617447990/logs/`.

### Job 129160752214

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T12:29:33Z, completed 2026-11-09T12:32:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129160752853

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T12:29:34Z, completed 2026-11-09T12:30:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42631957959

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T14:09:48Z. Last update: 2026-11-09T14:13:30Z. Latest attempt: 1.

Head: [`758e2c27116db8d78eb688537a4113d077fcba87`](https://github.com/pu-shd/celeste-archive/commit/758e2c27116db8d78eb688537a4113d077fcba87); original branch `ws/T10.3-planet-textures`.

Snapshot: `cartes/runs/42631957959/jobs.json` and `cartes/runs/42631957959/logs/`.

### Job 129210238758

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T14:09:52Z, completed 2026-11-09T14:13:29Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129210239197

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T14:09:52Z, completed 2026-11-09T14:10:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42633366992

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T14:18:20Z. Last update: 2026-11-09T14:21:53Z. Latest attempt: 1.

Head: [`0654b89e571e613ddc80f48c9b2cb07ecee0f9f2`](https://github.com/pu-shd/celeste-archive/commit/0654b89e571e613ddc80f48c9b2cb07ecee0f9f2); original branch `ws/T8.4-replacement-progress`.

Snapshot: `cartes/runs/42633366992/jobs.json` and `cartes/runs/42633366992/logs/`.

### Job 129215059780

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T14:18:24Z, completed 2026-11-09T14:21:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129215060148

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T14:18:24Z, completed 2026-11-09T14:19:03Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42635939116

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T14:34:03Z. Last update: 2026-11-09T14:37:27Z. Latest attempt: 1.

Head: [`2c235641786acfff98aee299c47fe45f9111ffb4`](https://github.com/pu-shd/celeste-archive/commit/2c235641786acfff98aee299c47fe45f9111ffb4); original branch `ws/T10.3-planet-textures`.

Snapshot: `cartes/runs/42635939116/jobs.json` and `cartes/runs/42635939116/logs/`.

### Job 129223976951

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T14:34:07Z, completed 2026-11-09T14:34:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129223977405

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T14:34:07Z, completed 2026-11-09T14:37:27Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42636792555

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T14:39:16Z. Last update: 2026-11-09T14:41:40Z. Latest attempt: 1.

Head: [`39dbcf774250fa6e4078ae19adfffe3fb936b76c`](https://github.com/pu-shd/celeste-archive/commit/39dbcf774250fa6e4078ae19adfffe3fb936b76c); original branch `ws/T10.7-data-notices`.

Snapshot: `cartes/runs/42636792555/jobs.json` and `cartes/runs/42636792555/logs/`.

### Job 129226952372

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T14:39:19Z, completed 2026-11-09T14:39:57Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129226952818

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T14:39:20Z, completed 2026-11-09T14:41:39Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42641816202

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T15:09:42Z. Last update: 2026-11-09T15:12:07Z. Latest attempt: 1.

Head: [`1c01926eb3ac4a8e10073c837c8d31bb7b1f30f4`](https://github.com/pu-shd/celeste-archive/commit/1c01926eb3ac4a8e10073c837c8d31bb7b1f30f4); original branch `ws/T8.4-replacements`.

Snapshot: `cartes/runs/42641816202/jobs.json` and `cartes/runs/42641816202/logs/`.

### Job 129244604736

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T15:09:46Z, completed 2026-11-09T15:12:06Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129244605353

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T15:09:46Z, completed 2026-11-09T15:10:24Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42642988864

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T15:16:26Z. Last update: 2026-11-09T15:19:55Z. Latest attempt: 1.

Head: [`d1929e9faa5aefde90c04a7a75ba028bbd3afe96`](https://github.com/pu-shd/celeste-archive/commit/d1929e9faa5aefde90c04a7a75ba028bbd3afe96); original branch `ws/T10.7-data-notices`.

Snapshot: `cartes/runs/42642988864/jobs.json` and `cartes/runs/42642988864/logs/`.

### Job 129248669380

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T15:16:29Z, completed 2026-11-09T15:17:14Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129248669696

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T15:16:30Z, completed 2026-11-09T15:19:54Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42646920335

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T15:39:47Z. Last update: 2026-11-09T15:42:32Z. Latest attempt: 1.

Head: [`2912bed3dfadb971d5ce63fde801586354e869c3`](https://github.com/pu-shd/celeste-archive/commit/2912bed3dfadb971d5ce63fde801586354e869c3); original branch `ws/T8.4-replacements`.

Snapshot: `cartes/runs/42646920335/jobs.json` and `cartes/runs/42646920335/logs/`.

### Job 129262547896

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T15:39:51Z, completed 2026-11-09T15:40:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129262548239

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T15:39:51Z, completed 2026-11-09T15:42:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42657811334

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **cancelled**.

Created: 2026-11-09T16:44:31Z. Last update: 2026-11-09T16:46:43Z. Latest attempt: 1.

Head: [`406a92ee5d20b235c837f0e82e71f8f209ee017c`](https://github.com/pu-shd/celeste-archive/commit/406a92ee5d20b235c837f0e82e71f8f209ee017c); original branch `ws/T13.1-legal-assets`.

Snapshot: `cartes/runs/42657811334/jobs.json` and `cartes/runs/42657811334/logs/`.

### Job 129300947936

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T16:44:35Z, completed 2026-11-09T16:45:22Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129300948765

validate-inputs; status `completed`, conclusion **cancelled**; started 2026-11-09T16:44:35Z, completed 2026-11-09T16:46:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | cancelled |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42658134183

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T16:46:26Z. Last update: 2026-11-09T16:48:59Z. Latest attempt: 1.

Head: [`9b4758d088a963649f1ae503acd85af706cb379d`](https://github.com/pu-shd/celeste-archive/commit/9b4758d088a963649f1ae503acd85af706cb379d); original branch `ws/T13.1-legal-assets`.

Snapshot: `cartes/runs/42658134183/jobs.json` and `cartes/runs/42658134183/logs/`.

### Job 129302237492

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T16:46:46Z, completed 2026-11-09T16:47:33Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129302238394

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T16:46:46Z, completed 2026-11-09T16:48:58Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42659595122

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T16:55:30Z. Last update: 2026-11-09T16:58:49Z. Latest attempt: 1.

Head: [`bdf26dfc7d263c8e45473fec405586f23eb1914f`](https://github.com/pu-shd/celeste-archive/commit/bdf26dfc7d263c8e45473fec405586f23eb1914f); original branch `ws/T13.2-sbom`.

Snapshot: `cartes/runs/42659595122/jobs.json` and `cartes/runs/42659595122/logs/`.

### Job 129307237914

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T16:55:33Z, completed 2026-11-09T16:58:48Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129307238343

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T16:55:33Z, completed 2026-11-09T16:56:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42660289241

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T16:59:53Z. Last update: 2026-11-09T17:02:54Z. Latest attempt: 1.

Head: [`c8170fff98cf7d6d66b9f29ad7d552bf2b8117ec`](https://github.com/pu-shd/celeste-archive/commit/c8170fff98cf7d6d66b9f29ad7d552bf2b8117ec); original branch `ws/T12.6-modification-notices`.

Snapshot: `cartes/runs/42660289241/jobs.json` and `cartes/runs/42660289241/logs/`.

### Job 129309731893

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T16:59:56Z, completed 2026-11-09T17:00:48Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129309732237

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T16:59:56Z, completed 2026-11-09T17:02:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42660410604

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-09T17:00:36Z. Last update: 2026-11-09T17:01:28Z. Latest attempt: 1.

Head: [`8f6a2cf03d15a4d08fee3fc7eaccc32d09a2bde0`](https://github.com/pu-shd/celeste-archive/commit/8f6a2cf03d15a4d08fee3fc7eaccc32d09a2bde0); original branch `ws/T13.3-source-coverage`.

Snapshot: `cartes/runs/42660410604/jobs.json` and `cartes/runs/42660410604/logs/`.

### Job 129310147345

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T17:00:40Z, completed 2026-11-09T17:01:27Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129310147978

validate-inputs; status `completed`, conclusion **failure**; started 2026-11-09T17:00:40Z, completed 2026-11-09T17:00:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | failure |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42660890552

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T17:03:37Z. Last update: 2026-11-09T17:06:45Z. Latest attempt: 1.

Head: [`153f11a0c4dc93a1b42415e4bef5d38c985f59f9`](https://github.com/pu-shd/celeste-archive/commit/153f11a0c4dc93a1b42415e4bef5d38c985f59f9); original branch `ws/T13.3-source-coverage`.

Snapshot: `cartes/runs/42660890552/jobs.json` and `cartes/runs/42660890552/logs/`.

### Job 129311843023

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T17:03:40Z, completed 2026-11-09T17:04:28Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129311843589

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T17:03:41Z, completed 2026-11-09T17:06:44Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42662492777

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T17:13:24Z. Last update: 2026-11-09T17:15:59Z. Latest attempt: 1.

Head: [`9d11e0aab2148201d12cf9daa76832d79d2d9cf9`](https://github.com/pu-shd/celeste-archive/commit/9d11e0aab2148201d12cf9daa76832d79d2d9cf9); original branch `ws/T13.3-source-coverage`.

Snapshot: `cartes/runs/42662492777/jobs.json` and `cartes/runs/42662492777/logs/`.

### Job 129317401660

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T17:13:28Z, completed 2026-11-09T17:15:58Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129317402034

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T17:13:28Z, completed 2026-11-09T17:14:17Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42663634509

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T17:20:24Z. Last update: 2026-11-09T17:23:50Z. Latest attempt: 1.

Head: [`a0abcd88f7477c34b88556ce970a228e7f7d63ab`](https://github.com/pu-shd/celeste-archive/commit/a0abcd88f7477c34b88556ce970a228e7f7d63ab); original branch `plan/celeste-rename`.

Snapshot: `cartes/runs/42663634509/jobs.json` and `cartes/runs/42663634509/logs/`.

### Job 129321401210

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T17:20:28Z, completed 2026-11-09T17:23:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129321401578

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T17:20:28Z, completed 2026-11-09T17:21:17Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42665902757

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T17:34:15Z. Last update: 2026-11-09T17:37:16Z. Latest attempt: 1.

Head: [`81a64b0f3078d83b64c1c43ca4bea6718f3523d6`](https://github.com/pu-shd/celeste-archive/commit/81a64b0f3078d83b64c1c43ca4bea6718f3523d6); original branch `ws/T13.1-legal-assets`.

Snapshot: `cartes/runs/42665902757/jobs.json` and `cartes/runs/42665902757/logs/`.

### Job 129329344396

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T17:34:19Z, completed 2026-11-09T17:37:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129329345118

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T17:34:19Z, completed 2026-11-09T17:35:05Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42665915664

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T17:34:20Z. Last update: 2026-11-09T17:37:02Z. Latest attempt: 1.

Head: [`5a162adfd1c51df2990f00974cd7c3b07cb84deb`](https://github.com/pu-shd/celeste-archive/commit/5a162adfd1c51df2990f00974cd7c3b07cb84deb); original branch `ws/T13.2-sbom`.

Snapshot: `cartes/runs/42665915664/jobs.json` and `cartes/runs/42665915664/logs/`.

### Job 129329389188

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T17:34:24Z, completed 2026-11-09T17:35:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129329389583

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T17:34:23Z, completed 2026-11-09T17:37:02Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42669481373

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T17:56:34Z. Last update: 2026-11-09T18:00:11Z. Latest attempt: 1.

Head: [`2e10c11d868edf17d7e59af3351ef3bba4ffc3c0`](https://github.com/pu-shd/celeste-archive/commit/2e10c11d868edf17d7e59af3351ef3bba4ffc3c0); original branch `ws/T13.2-sbom`.

Snapshot: `cartes/runs/42669481373/jobs.json` and `cartes/runs/42669481373/logs/`.

### Job 129341875592

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T17:56:38Z, completed 2026-11-09T18:00:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129341875968

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T17:56:39Z, completed 2026-11-09T17:57:25Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42675885923

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-09T18:39:07Z. Last update: 2026-11-09T18:39:52Z. Latest attempt: 1.

Head: [`dae122f316a33a058945d711a88c1d0430045941`](https://github.com/pu-shd/celeste-archive/commit/dae122f316a33a058945d711a88c1d0430045941); original branch `ws/T13.3-source-coverage`.

Snapshot: `cartes/runs/42675885923/jobs.json` and `cartes/runs/42675885923/logs/`.

### Job 129357006650

validate-inputs; status `completed`, conclusion **failure**; started 2026-11-09T18:39:11Z, completed 2026-11-09T18:39:22Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | failure |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129357007012

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T18:39:11Z, completed 2026-11-09T18:39:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42676163566

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T18:41:00Z. Last update: 2026-11-09T18:44:40Z. Latest attempt: 1.

Head: [`ca343de0f04a0054dfe8ec575ada1a60c484560b`](https://github.com/pu-shd/celeste-archive/commit/ca343de0f04a0054dfe8ec575ada1a60c484560b); original branch `ws/T13.3-source-coverage`.

Snapshot: `cartes/runs/42676163566/jobs.json` and `cartes/runs/42676163566/logs/`.

### Job 129357976742

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T18:41:04Z, completed 2026-11-09T18:44:39Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129357976865

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T18:41:04Z, completed 2026-11-09T18:41:44Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42676845907

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T18:45:31Z. Last update: 2026-11-09T18:48:15Z. Latest attempt: 1.

Head: [`5bbeaa1f12749967a70bc3f2ea77bb2d2adc7103`](https://github.com/pu-shd/celeste-archive/commit/5bbeaa1f12749967a70bc3f2ea77bb2d2adc7103); original branch `ws/T13.4-rights-review`.

Snapshot: `cartes/runs/42676845907/jobs.json` and `cartes/runs/42676845907/logs/`.

### Job 129360391821

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T18:45:34Z, completed 2026-11-09T18:46:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129360392325

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T18:45:35Z, completed 2026-11-09T18:48:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42677025669

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T18:46:38Z. Last update: 2026-11-09T18:50:12Z. Latest attempt: 1.

Head: [`7e0e08ffbb905ef06beffd58f5d64e1df6f65fbd`](https://github.com/pu-shd/celeste-archive/commit/7e0e08ffbb905ef06beffd58f5d64e1df6f65fbd); original branch `ws/T14.1-existing-profile`.

Snapshot: `cartes/runs/42677025669/jobs.json` and `cartes/runs/42677025669/logs/`.

### Job 129361045550

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T18:46:43Z, completed 2026-11-09T18:47:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129361045719

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T18:46:42Z, completed 2026-11-09T18:50:11Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42677251910

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T18:48:04Z. Last update: 2026-11-09T18:50:53Z. Latest attempt: 1.

Head: [`fd3e110c32f66bc426d7b868afd892a88ec45c86`](https://github.com/pu-shd/celeste-archive/commit/fd3e110c32f66bc426d7b868afd892a88ec45c86); original branch `ws/T13.2-sbom`.

Snapshot: `cartes/runs/42677251910/jobs.json` and `cartes/runs/42677251910/logs/`.

### Job 129361842569

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T18:48:08Z, completed 2026-11-09T18:48:57Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129361843245

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T18:48:08Z, completed 2026-11-09T18:50:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42677705384

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T18:51:00Z. Last update: 2026-11-09T18:53:32Z. Latest attempt: 1.

Head: [`2cd5cc38d6cae2d4ec1bda3cf1c4dd3d7fedc65c`](https://github.com/pu-shd/celeste-archive/commit/2cd5cc38d6cae2d4ec1bda3cf1c4dd3d7fedc65c); original branch `ws/T13.2-sbom`.

Snapshot: `cartes/runs/42677705384/jobs.json` and `cartes/runs/42677705384/logs/`.

### Job 129363471574

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T18:51:05Z, completed 2026-11-09T18:51:50Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129363472024

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T18:51:05Z, completed 2026-11-09T18:53:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42677947571

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **cancelled**.

Created: 2026-11-09T18:52:35Z. Last update: 2026-11-09T18:54:22Z. Latest attempt: 1.

Head: [`304da8587dd63a8ec104eb7acebb45f25c6c0311`](https://github.com/pu-shd/celeste-archive/commit/304da8587dd63a8ec104eb7acebb45f25c6c0311); original branch `ws/T14.1-existing-profile`.

Snapshot: `cartes/runs/42677947571/jobs.json` and `cartes/runs/42677947571/logs/`.

### Job 129364331268

validate-inputs; status `completed`, conclusion **cancelled**; started 2026-11-09T18:52:38Z, completed 2026-11-09T18:54:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | cancelled |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129364331863

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T18:52:39Z, completed 2026-11-09T18:53:28Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42678184886

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T18:54:07Z. Last update: 2026-11-09T18:57:39Z. Latest attempt: 1.

Head: [`8cddef221492c967d3c6b3a5f93981bf901be11d`](https://github.com/pu-shd/celeste-archive/commit/8cddef221492c967d3c6b3a5f93981bf901be11d); original branch `ws/T14.1-existing-profile`.

Snapshot: `cartes/runs/42678184886/jobs.json` and `cartes/runs/42678184886/logs/`.

### Job 129365306527

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T18:54:25Z, completed 2026-11-09T18:57:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129365306790

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T18:54:25Z, completed 2026-11-09T18:55:11Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42679339816

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T19:01:27Z. Last update: 2026-11-09T19:04:14Z. Latest attempt: 1.

Head: [`b5b3b4806f657248084c45254d2d76882a2758eb`](https://github.com/pu-shd/celeste-archive/commit/b5b3b4806f657248084c45254d2d76882a2758eb); original branch `ws/T14.1-existing-profile`.

Snapshot: `cartes/runs/42679339816/jobs.json` and `cartes/runs/42679339816/logs/`.

### Job 129369314993

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T19:01:31Z, completed 2026-11-09T19:04:13Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129369315540

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T19:01:31Z, completed 2026-11-09T19:02:14Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42680399866

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **cancelled**.

Created: 2026-11-09T19:08:01Z. Last update: 2026-11-09T19:09:34Z. Latest attempt: 1.

Head: [`0a08f82b715b4cd54aaf48e0b077926fedd665ca`](https://github.com/pu-shd/celeste-archive/commit/0a08f82b715b4cd54aaf48e0b077926fedd665ca); original branch `ws/T14.1-guest-revision`.

Snapshot: `cartes/runs/42680399866/jobs.json` and `cartes/runs/42680399866/logs/`.

### Job 129373058419

validate-inputs; status `completed`, conclusion **cancelled**; started 2026-11-09T19:08:05Z, completed 2026-11-09T19:09:33Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | cancelled |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129373058579

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T19:08:06Z, completed 2026-11-09T19:08:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42680602914

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T19:09:17Z. Last update: 2026-11-09T19:12:40Z. Latest attempt: 1.

Head: [`dc03114c4e94f56f76c135a61ec291a7196a675f`](https://github.com/pu-shd/celeste-archive/commit/dc03114c4e94f56f76c135a61ec291a7196a675f); original branch `ws/T14.1-guest-revision`.

Snapshot: `cartes/runs/42680602914/jobs.json` and `cartes/runs/42680602914/logs/`.

### Job 129373940733

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T19:09:38Z, completed 2026-11-09T19:12:39Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129373941856

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T19:09:38Z, completed 2026-11-09T19:10:35Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42683247183

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T19:25:48Z. Last update: 2026-11-09T19:29:17Z. Latest attempt: 1.

Head: [`bd6d1a3cc30a0fa83f43b36af076ab7684468449`](https://github.com/pu-shd/celeste-archive/commit/bd6d1a3cc30a0fa83f43b36af076ab7684468449); original branch `ws/T14.1-handoff`.

Snapshot: `cartes/runs/42683247183/jobs.json` and `cartes/runs/42683247183/logs/`.

### Job 129383125832

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T19:25:52Z, completed 2026-11-09T19:26:39Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129383126092

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T19:25:52Z, completed 2026-11-09T19:29:16Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42696493374

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T20:48:40Z. Last update: 2026-11-09T20:51:23Z. Latest attempt: 1.

Head: [`5cfbd265d04717b51fec1a018101577859788fb3`](https://github.com/pu-shd/celeste-archive/commit/5cfbd265d04717b51fec1a018101577859788fb3); original branch `ws/T14.1-handoff`.

Snapshot: `cartes/runs/42696493374/jobs.json` and `cartes/runs/42696493374/logs/`.

### Job 129429607474

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T20:48:45Z, completed 2026-11-09T20:49:34Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129429607689

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T20:48:45Z, completed 2026-11-09T20:51:22Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42704790715

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T21:40:56Z. Last update: 2026-11-09T21:43:37Z. Latest attempt: 1.

Head: [`14ea00213193814856f418b54241edd4909e5c2f`](https://github.com/pu-shd/celeste-archive/commit/14ea00213193814856f418b54241edd4909e5c2f); original branch `ws/92-upstream-5056`.

Snapshot: `cartes/runs/42704790715/jobs.json` and `cartes/runs/42704790715/logs/`.

### Job 129458631419

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T21:41:00Z, completed 2026-11-09T21:43:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129458631911

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T21:41:00Z, completed 2026-11-09T21:41:46Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42714363316

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T22:43:12Z. Last update: 2026-11-09T22:46:58Z. Latest attempt: 1.

Head: [`0fc4b20686f41ff33b7ebf8bb30b8c1a9688adf0`](https://github.com/pu-shd/celeste-archive/commit/0fc4b20686f41ff33b7ebf8bb30b8c1a9688adf0); original branch `ws/92-build-evidence`.

Snapshot: `cartes/runs/42714363316/jobs.json` and `cartes/runs/42714363316/logs/`.

### Job 129491915313

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T22:43:16Z, completed 2026-11-09T22:46:57Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129491915545

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T22:43:16Z, completed 2026-11-09T22:44:02Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42719010326

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T23:15:49Z. Last update: 2026-11-09T23:19:38Z. Latest attempt: 1.

Head: [`fa2663f9f0533d2279d6e909535af4dee058d945`](https://github.com/pu-shd/celeste-archive/commit/fa2663f9f0533d2279d6e909535af4dee058d945); original branch `ws/T12.8-celeste`.

Snapshot: `cartes/runs/42719010326/jobs.json` and `cartes/runs/42719010326/logs/`.

### Job 129507874371

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T23:15:54Z, completed 2026-11-09T23:19:37Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129507874777

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T23:15:54Z, completed 2026-11-09T23:16:37Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42720813560

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T23:29:06Z. Last update: 2026-11-09T23:31:31Z. Latest attempt: 1.

Head: [`f125662eb338ceab80c2e815b3a8cef6a347a2c9`](https://github.com/pu-shd/celeste-archive/commit/f125662eb338ceab80c2e815b3a8cef6a347a2c9); original branch `ws/92-accepted`.

Snapshot: `cartes/runs/42720813560/jobs.json` and `cartes/runs/42720813560/logs/`.

### Job 129514010754

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T23:29:10Z, completed 2026-11-09T23:29:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129514011216

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T23:29:11Z, completed 2026-11-09T23:31:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42724098688

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-09T23:53:50Z. Last update: 2026-11-09T23:56:53Z. Latest attempt: 1.

Head: [`e5b3630ea59474894090d0e6cba1fb85955a722e`](https://github.com/pu-shd/celeste-archive/commit/e5b3630ea59474894090d0e6cba1fb85955a722e); original branch `ws/T12.8-celeste`.

Snapshot: `cartes/runs/42724098688/jobs.json` and `cartes/runs/42724098688/logs/`.

### Job 129525162735

lint-and-test; status `completed`, conclusion **success**; started 2026-11-09T23:53:54Z, completed 2026-11-09T23:54:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129525163387

validate-inputs; status `completed`, conclusion **success**; started 2026-11-09T23:53:54Z, completed 2026-11-09T23:56:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42728173947

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T00:25:20Z. Last update: 2026-11-10T00:27:26Z. Latest attempt: 1.

Head: [`9eae1bad264e776a3548cc9f9d7944324f1d560a`](https://github.com/pu-shd/celeste-archive/commit/9eae1bad264e776a3548cc9f9d7944324f1d560a); original branch `ws/T12.8-finalize`.

Snapshot: `cartes/runs/42728173947/jobs.json` and `cartes/runs/42728173947/logs/`.

### Job 129539087319

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T00:25:25Z, completed 2026-11-10T00:26:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129539087629

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T00:25:25Z, completed 2026-11-10T00:27:25Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42728971527

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-10T00:31:38Z. Last update: 2026-11-10T00:32:29Z. Latest attempt: 1.

Head: [`e1f0b1aff00fcca126d9f17f4d66e05100376835`](https://github.com/pu-shd/celeste-archive/commit/e1f0b1aff00fcca126d9f17f4d66e05100376835); original branch `celeste`.

Snapshot: `cartes/runs/42728971527/jobs.json` and `cartes/runs/42728971527/logs/`.

### Job 129541808188

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T00:31:42Z, completed 2026-11-10T00:32:28Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129541808415

validate-inputs; status `completed`, conclusion **failure**; started 2026-11-10T00:31:42Z, completed 2026-11-10T00:31:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | failure |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42729275745

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T00:34:02Z. Last update: 2026-11-10T00:37:25Z. Latest attempt: 1.

Head: [`119efa52ba4cd342d475ef9c04222c3c3f1e875e`](https://github.com/pu-shd/celeste-archive/commit/119efa52ba4cd342d475ef9c04222c3c3f1e875e); original branch `ws/122-https-validation`.

Snapshot: `cartes/runs/42729275745/jobs.json` and `cartes/runs/42729275745/logs/`.

### Job 129542843626

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T00:34:05Z, completed 2026-11-10T00:37:24Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129542843908

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T00:34:06Z, completed 2026-11-10T00:34:56Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42729757687

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T00:37:50Z. Last update: 2026-11-10T00:41:19Z. Latest attempt: 1.

Head: [`e5ba66a19a41e20750807012a5cfdb57b28f331e`](https://github.com/pu-shd/celeste-archive/commit/e5ba66a19a41e20750807012a5cfdb57b28f331e); original branch `celeste`.

Snapshot: `cartes/runs/42729757687/jobs.json` and `cartes/runs/42729757687/logs/`.

### Job 129544503420

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T00:37:53Z, completed 2026-11-10T00:41:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129544503681

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T00:37:54Z, completed 2026-11-10T00:38:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42741888915

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **cancelled**.

Created: 2026-11-10T02:18:52Z. Last update: 2026-11-10T02:20:10Z. Latest attempt: 1.

Head: [`a6ecc9e3dcbdc04e7512ecd0e01be8d73ce34859`](https://github.com/pu-shd/celeste-archive/commit/a6ecc9e3dcbdc04e7512ecd0e01be8d73ce34859); original branch `ws/122-acceptance`.

Snapshot: `cartes/runs/42741888915/jobs.json` and `cartes/runs/42741888915/logs/`.

### Job 129584697372

validate-inputs; status `completed`, conclusion **cancelled**; started 2026-11-10T02:18:57Z, completed 2026-11-10T02:20:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | cancelled |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129584697862

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T02:18:57Z, completed 2026-11-10T02:19:50Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42742002516

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T02:19:52Z. Last update: 2026-11-10T02:23:05Z. Latest attempt: 1.

Head: [`5cd95483ec1ca42b9297fb89d72c53d3350b5b40`](https://github.com/pu-shd/celeste-archive/commit/5cd95483ec1ca42b9297fb89d72c53d3350b5b40); original branch `ws/122-acceptance`.

Snapshot: `cartes/runs/42742002516/jobs.json` and `cartes/runs/42742002516/logs/`.

### Job 129585190774

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T02:20:14Z, completed 2026-11-10T02:23:05Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129585190962

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T02:20:13Z, completed 2026-11-10T02:20:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42742795843

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T02:26:38Z. Last update: 2026-11-10T02:29:38Z. Latest attempt: 1.

Head: [`15c2866b5eaa70c6c9d139519a67e7b3c9f66718`](https://github.com/pu-shd/celeste-archive/commit/15c2866b5eaa70c6c9d139519a67e7b3c9f66718); original branch `celeste`.

Snapshot: `cartes/runs/42742795843/jobs.json` and `cartes/runs/42742795843/logs/`.

### Job 129587706392

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T02:26:42Z, completed 2026-11-10T02:27:19Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129587706972

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T02:26:42Z, completed 2026-11-10T02:29:37Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42744095785

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T02:37:57Z. Last update: 2026-11-10T02:40:35Z. Latest attempt: 1.

Head: [`20cb06c886003948d47168afc52f252e96b236b3`](https://github.com/pu-shd/celeste-archive/commit/20cb06c886003948d47168afc52f252e96b236b3); original branch `ws/T12.3-ui`.

Snapshot: `cartes/runs/42744095785/jobs.json` and `cartes/runs/42744095785/logs/`.

### Job 129591942890

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T02:38:02Z, completed 2026-11-10T02:40:34Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129591943370

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T02:38:02Z, completed 2026-11-10T02:38:40Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42744513963

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T02:41:48Z. Last update: 2026-11-10T02:44:43Z. Latest attempt: 1.

Head: [`6a61cbec6c5bd1f26b8557bcf894e441edcac185`](https://github.com/pu-shd/celeste-archive/commit/6a61cbec6c5bd1f26b8557bcf894e441edcac185); original branch `celeste`.

Snapshot: `cartes/runs/42744513963/jobs.json` and `cartes/runs/42744513963/logs/`.

### Job 129593301764

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T02:41:51Z, completed 2026-11-10T02:42:37Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129593302073

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T02:41:52Z, completed 2026-11-10T02:44:43Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42748666423

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T03:19:19Z. Last update: 2026-11-10T03:22:30Z. Latest attempt: 1.

Head: [`ee43f04a333fdc396a4d74021e7163531d61ba71`](https://github.com/pu-shd/celeste-archive/commit/ee43f04a333fdc396a4d74021e7163531d61ba71); original branch `ws/T12.2-icon-drafts`.

Snapshot: `cartes/runs/42748666423/jobs.json` and `cartes/runs/42748666423/logs/`.

### Job 129606776423

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T03:19:23Z, completed 2026-11-10T03:20:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129606776710

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T03:19:23Z, completed 2026-11-10T03:22:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42750416997

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T03:35:18Z. Last update: 2026-11-10T03:38:44Z. Latest attempt: 1.

Head: [`630f79aa3653c8b42b5cc777e8dab058ec5882f4`](https://github.com/pu-shd/celeste-archive/commit/630f79aa3653c8b42b5cc777e8dab058ec5882f4); original branch `celeste`.

Snapshot: `cartes/runs/42750416997/jobs.json` and `cartes/runs/42750416997/logs/`.

### Job 129612443734

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T03:35:22Z, completed 2026-11-10T03:38:44Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129612444022

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T03:35:22Z, completed 2026-11-10T03:36:12Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42753741277

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T04:06:51Z. Last update: 2026-11-10T04:09:49Z. Latest attempt: 1.

Head: [`4524d9fa6f8b7da21269641502f1e0bae890ef78`](https://github.com/pu-shd/celeste-archive/commit/4524d9fa6f8b7da21269641502f1e0bae890ef78); original branch `ws/T12.1-branding`.

Snapshot: `cartes/runs/42753741277/jobs.json` and `cartes/runs/42753741277/logs/`.

### Job 129623162202

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T04:06:55Z, completed 2026-11-10T04:07:45Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129623162765

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T04:06:55Z, completed 2026-11-10T04:09:48Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42754101020

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T04:10:06Z. Last update: 2026-11-10T04:13:41Z. Latest attempt: 1.

Head: [`48457c935a33cb76b664f6aabf10acf6d9b0f418`](https://github.com/pu-shd/celeste-archive/commit/48457c935a33cb76b664f6aabf10acf6d9b0f418); original branch `celeste`.

Snapshot: `cartes/runs/42754101020/jobs.json` and `cartes/runs/42754101020/logs/`.

### Job 129624327153

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T04:10:11Z, completed 2026-11-10T04:10:59Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129624327518

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T04:10:10Z, completed 2026-11-10T04:13:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42763257652

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T05:37:07Z. Last update: 2026-11-10T05:39:31Z. Latest attempt: 1.

Head: [`7e77f2417c449906547f80d9dc7a211fdf8e9932`](https://github.com/pu-shd/celeste-archive/commit/7e77f2417c449906547f80d9dc7a211fdf8e9932); original branch `ws/T12.5-network`.

Snapshot: `cartes/runs/42763257652/jobs.json` and `cartes/runs/42763257652/logs/`.

### Job 129653676789

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T05:37:12Z, completed 2026-11-10T05:39:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129653677559

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T05:37:12Z, completed 2026-11-10T05:38:00Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42763534101

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T05:39:54Z. Last update: 2026-11-10T05:43:16Z. Latest attempt: 1.

Head: [`a32cb314d95a04f633fb8fb3f090b229d4cffa50`](https://github.com/pu-shd/celeste-archive/commit/a32cb314d95a04f633fb8fb3f090b229d4cffa50); original branch `celeste`.

Snapshot: `cartes/runs/42763534101/jobs.json` and `cartes/runs/42763534101/logs/`.

### Job 129654596455

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T05:39:59Z, completed 2026-11-10T05:40:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129654596894

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T05:39:59Z, completed 2026-11-10T05:43:16Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42767520650

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T06:17:32Z. Last update: 2026-11-10T06:20:18Z. Latest attempt: 1.

Head: [`778e75a539f350c0f17b5fc6aaaacef7ca042d77`](https://github.com/pu-shd/celeste-archive/commit/778e75a539f350c0f17b5fc6aaaacef7ca042d77); original branch `ws/T12.4-profile-import`.

Snapshot: `cartes/runs/42767520650/jobs.json` and `cartes/runs/42767520650/logs/`.

### Job 129667386660

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T06:17:35Z, completed 2026-11-10T06:18:16Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129667387265

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T06:17:36Z, completed 2026-11-10T06:20:17Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42767874386

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T06:20:41Z. Last update: 2026-11-10T06:24:55Z. Latest attempt: 1.

Head: [`572553ebb77238da6b0b159b93d314aff9f4fe71`](https://github.com/pu-shd/celeste-archive/commit/572553ebb77238da6b0b159b93d314aff9f4fe71); original branch `celeste`.

Snapshot: `cartes/runs/42767874386/jobs.json` and `cartes/runs/42767874386/logs/`.

### Job 129668535523

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T06:20:46Z, completed 2026-11-10T06:21:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129668535755

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T06:20:45Z, completed 2026-11-10T06:24:54Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42768765665

Workflow: **upstream-check**. Event: `schedule`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T06:28:44Z. Last update: 2026-11-10T06:29:02Z. Latest attempt: 1.

Head: [`572553ebb77238da6b0b159b93d314aff9f4fe71`](https://github.com/pu-shd/celeste-archive/commit/572553ebb77238da6b0b159b93d314aff9f4fe71); original branch `celeste`.

Snapshot: `cartes/runs/42768765665/jobs.json` and `cartes/runs/42768765665/logs/`.

### Job 129671395108

check; status `completed`, conclusion **success**; started 2026-11-10T06:28:48Z, completed 2026-11-10T06:29:01Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Record upstream status and open a fork-review issue if needed | completed | success |
| Run actions/upload-artifact&#64;cf430e030ddbb5b0abf93d22962f4752f3646cd9 | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42771541675

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T06:53:36Z. Last update: 2026-11-10T06:57:27Z. Latest attempt: 1.

Head: [`5efc83242ad06443b245c71e5ce113cbe3299106`](https://github.com/pu-shd/celeste-archive/commit/5efc83242ad06443b245c71e5ce113cbe3299106); original branch `ws/T12.4-clean-profile`.

Snapshot: `cartes/runs/42771541675/jobs.json` and `cartes/runs/42771541675/logs/`.

### Job 129680260825

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T06:53:40Z, completed 2026-11-10T06:54:35Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129680261138

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T06:53:41Z, completed 2026-11-10T06:57:26Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42771967753

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T06:57:35Z. Last update: 2026-11-10T07:00:30Z. Latest attempt: 1.

Head: [`0739bb9067e2d43c41dd854b80f1c8dea1e3a2f0`](https://github.com/pu-shd/celeste-archive/commit/0739bb9067e2d43c41dd854b80f1c8dea1e3a2f0); original branch `celeste`.

Snapshot: `cartes/runs/42771967753/jobs.json` and `cartes/runs/42771967753/logs/`.

### Job 129681627916

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T06:57:39Z, completed 2026-11-10T06:58:25Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129681628553

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T06:57:39Z, completed 2026-11-10T07:00:29Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42774758243

Workflow: **release-validation**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T07:21:49Z. Last update: 2026-11-10T07:22:02Z. Latest attempt: 1.

Head: [`e3605bdc5778d444f339b925e7c1ce0e2d6aaddb`](https://github.com/pu-shd/celeste-archive/commit/e3605bdc5778d444f339b925e7c1ce0e2d6aaddb); original branch `ws/T12.7-versioning`.

Snapshot: `cartes/runs/42774758243/jobs.json` and `cartes/runs/42774758243/logs/`.

### Job 129690554777

evidence; status `completed`, conclusion **success**; started 2026-11-10T07:21:52Z, completed 2026-11-10T07:22:01Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Validate release records | completed | success |
| Published assets match recorded hashes | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42774758460

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T07:21:49Z. Last update: 2026-11-10T07:25:00Z. Latest attempt: 1.

Head: [`e3605bdc5778d444f339b925e7c1ce0e2d6aaddb`](https://github.com/pu-shd/celeste-archive/commit/e3605bdc5778d444f339b925e7c1ce0e2d6aaddb); original branch `ws/T12.7-versioning`.

Snapshot: `cartes/runs/42774758460/jobs.json` and `cartes/runs/42774758460/logs/`.

### Job 129690559003

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T07:21:53Z, completed 2026-11-10T07:24:59Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129690560162

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T07:21:54Z, completed 2026-11-10T07:22:47Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42775649758

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T07:29:36Z. Last update: 2026-11-10T07:32:12Z. Latest attempt: 1.

Head: [`bb905056c630076165fc3772fa02cf90178fd8b8`](https://github.com/pu-shd/celeste-archive/commit/bb905056c630076165fc3772fa02cf90178fd8b8); original branch `celeste`.

Snapshot: `cartes/runs/42775649758/jobs.json` and `cartes/runs/42775649758/logs/`.

### Job 129693425616

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T07:29:41Z, completed 2026-11-10T07:32:11Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129693425731

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T07:29:40Z, completed 2026-11-10T07:30:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42780509743

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T08:10:04Z. Last update: 2026-11-10T08:13:33Z. Latest attempt: 1.

Head: [`143e900f450e3d6f4511f5b20d98034adb140e56`](https://github.com/pu-shd/celeste-archive/commit/143e900f450e3d6f4511f5b20d98034adb140e56); original branch `ws/T12.7-acceptance`.

Snapshot: `cartes/runs/42780509743/jobs.json` and `cartes/runs/42780509743/logs/`.

### Job 129709140211

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T08:10:08Z, completed 2026-11-10T08:13:32Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129709140413

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T08:10:08Z, completed 2026-11-10T08:10:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42785477196

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T08:48:09Z. Last update: 2026-11-10T08:51:19Z. Latest attempt: 1.

Head: [`841f2c810b262819dadb0e3b4224e5e819bf7559`](https://github.com/pu-shd/celeste-archive/commit/841f2c810b262819dadb0e3b4224e5e819bf7559); original branch `celeste`.

Snapshot: `cartes/runs/42785477196/jobs.json` and `cartes/runs/42785477196/logs/`.

### Job 129725479487

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T08:48:13Z, completed 2026-11-10T08:49:02Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129725479654

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T08:48:13Z, completed 2026-11-10T08:51:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42787000299

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T08:59:54Z. Last update: 2026-11-10T09:04:04Z. Latest attempt: 1.

Head: [`382ba0d9347e252805758e61a61317cd45d1a138`](https://github.com/pu-shd/celeste-archive/commit/382ba0d9347e252805758e61a61317cd45d1a138); original branch `ws/T10.8-pipeline-evidence`.

Snapshot: `cartes/runs/42787000299/jobs.json` and `cartes/runs/42787000299/logs/`.

### Job 129730650323

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T08:59:58Z, completed 2026-11-10T09:00:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129730651016

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T08:59:58Z, completed 2026-11-10T09:04:03Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42788950364

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T09:13:54Z. Last update: 2026-11-10T09:17:37Z. Latest attempt: 1.

Head: [`5c90abc6bec6e7e0e871466cbb3f53757bba50e8`](https://github.com/pu-shd/celeste-archive/commit/5c90abc6bec6e7e0e871466cbb3f53757bba50e8); original branch `celeste`.

Snapshot: `cartes/runs/42788950364/jobs.json` and `cartes/runs/42788950364/logs/`.

### Job 129737177185

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T09:13:59Z, completed 2026-11-10T09:17:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129737177437

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T09:13:59Z, completed 2026-11-10T09:14:47Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42792908542

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T09:42:08Z. Last update: 2026-11-10T09:44:25Z. Latest attempt: 1.

Head: [`445481bbffbb123cdbe056a9eb282273dfb548ee`](https://github.com/pu-shd/celeste-archive/commit/445481bbffbb123cdbe056a9eb282273dfb548ee); original branch `ws/T10.8-free-default`.

Snapshot: `cartes/runs/42792908542/jobs.json` and `cartes/runs/42792908542/logs/`.

### Job 129750628898

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T09:42:12Z, completed 2026-11-10T09:42:54Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129750629389

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T09:42:12Z, completed 2026-11-10T09:44:24Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42793336442

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T09:45:14Z. Last update: 2026-11-10T09:48:54Z. Latest attempt: 1.

Head: [`f94843e1abf02bda54f1c25a1a8ea84072891146`](https://github.com/pu-shd/celeste-archive/commit/f94843e1abf02bda54f1c25a1a8ea84072891146); original branch `celeste`.

Snapshot: `cartes/runs/42793336442/jobs.json` and `cartes/runs/42793336442/logs/`.

### Job 129752072072

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T09:45:47Z, completed 2026-11-10T09:46:36Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129752072345

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T09:45:46Z, completed 2026-11-10T09:48:54Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42797418939

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T10:14:14Z. Last update: 2026-11-10T10:17:26Z. Latest attempt: 1.

Head: [`800183921dec42abf56521564e7ba1529ae33cf8`](https://github.com/pu-shd/celeste-archive/commit/800183921dec42abf56521564e7ba1529ae33cf8); original branch `ws/T10.8-free-default-acceptance`.

Snapshot: `cartes/runs/42797418939/jobs.json` and `cartes/runs/42797418939/logs/`.

### Job 129766025864

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T10:14:18Z, completed 2026-11-10T10:15:10Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129766026394

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T10:14:18Z, completed 2026-11-10T10:17:25Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42798404940

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T10:21:10Z. Last update: 2026-11-10T10:24:34Z. Latest attempt: 1.

Head: [`d74b8533cc3d96a914d504f4a74ee4cd0a8a8858`](https://github.com/pu-shd/celeste-archive/commit/d74b8533cc3d96a914d504f4a74ee4cd0a8a8858); original branch `celeste`.

Snapshot: `cartes/runs/42798404940/jobs.json` and `cartes/runs/42798404940/logs/`.

### Job 129769364304

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T10:21:14Z, completed 2026-11-10T10:24:33Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129769364463

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T10:21:14Z, completed 2026-11-10T10:22:03Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42805117216

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T11:09:18Z. Last update: 2026-11-10T11:11:31Z. Latest attempt: 1.

Head: [`e72c8dd22733490d3903c70d6eee80e0b5d020a7`](https://github.com/pu-shd/celeste-archive/commit/e72c8dd22733490d3903c70d6eee80e0b5d020a7); original branch `ws/T10.8-optional-native`.

Snapshot: `cartes/runs/42805117216/jobs.json` and `cartes/runs/42805117216/logs/`.

### Job 129792150433

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T11:09:22Z, completed 2026-11-10T11:10:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129792151150

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T11:09:22Z, completed 2026-11-10T11:11:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42809177181

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T11:38:55Z. Last update: 2026-11-10T11:41:51Z. Latest attempt: 1.

Head: [`5f5fb0183b42b962b68ef45deeedccd5f1dba777`](https://github.com/pu-shd/celeste-archive/commit/5f5fb0183b42b962b68ef45deeedccd5f1dba777); original branch `ws/T10.8-optional-native`.

Snapshot: `cartes/runs/42809177181/jobs.json` and `cartes/runs/42809177181/logs/`.

### Job 129805955339

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T11:38:58Z, completed 2026-11-10T11:39:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129805955646

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T11:38:58Z, completed 2026-11-10T11:41:50Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42809755554

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T11:43:15Z. Last update: 2026-11-10T11:45:50Z. Latest attempt: 1.

Head: [`27fe159b6fa7b6215de98867a3f614a92ba58fef`](https://github.com/pu-shd/celeste-archive/commit/27fe159b6fa7b6215de98867a3f614a92ba58fef); original branch `celeste`.

Snapshot: `cartes/runs/42809755554/jobs.json` and `cartes/runs/42809755554/logs/`.

### Job 129807930019

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T11:43:19Z, completed 2026-11-10T11:45:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129807930317

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T11:43:19Z, completed 2026-11-10T11:44:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42810664740

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T11:49:57Z. Last update: 2026-11-10T11:52:39Z. Latest attempt: 1.

Head: [`deb6b40f3ad521041a4404867287b71e375915cc`](https://github.com/pu-shd/celeste-archive/commit/deb6b40f3ad521041a4404867287b71e375915cc); original branch `ws/T10.8-source-agent-env`.

Snapshot: `cartes/runs/42810664740/jobs.json` and `cartes/runs/42810664740/logs/`.

### Job 129810961764

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T11:50:00Z, completed 2026-11-10T11:50:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129810961981

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T11:50:00Z, completed 2026-11-10T11:52:38Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42811046988

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T11:52:47Z. Last update: 2026-11-10T11:55:29Z. Latest attempt: 1.

Head: [`1fc8e940887748d4a6a768ced216400b36f46ad6`](https://github.com/pu-shd/celeste-archive/commit/1fc8e940887748d4a6a768ced216400b36f46ad6); original branch `celeste`.

Snapshot: `cartes/runs/42811046988/jobs.json` and `cartes/runs/42811046988/logs/`.

### Job 129812255030

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T11:52:50Z, completed 2026-11-10T11:53:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129812255692

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T11:52:50Z, completed 2026-11-10T11:55:28Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42814845988

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T12:20:02Z. Last update: 2026-11-10T12:23:41Z. Latest attempt: 1.

Head: [`5c550f39d32b79e3d86ecca8842df455abee2c57`](https://github.com/pu-shd/celeste-archive/commit/5c550f39d32b79e3d86ecca8842df455abee2c57); original branch `ws/T12.8-pipeline-identity`.

Snapshot: `cartes/runs/42814845988/jobs.json` and `cartes/runs/42814845988/logs/`.

### Job 129825204697

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T12:20:05Z, completed 2026-11-10T12:20:58Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129825205286

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T12:20:06Z, completed 2026-11-10T12:23:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42815395158

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T12:23:52Z. Last update: 2026-11-10T12:25:57Z. Latest attempt: 1.

Head: [`b5deff286bb7d250e943378260d69d1c47ec9c3d`](https://github.com/pu-shd/celeste-archive/commit/b5deff286bb7d250e943378260d69d1c47ec9c3d); original branch `celeste`.

Snapshot: `cartes/runs/42815395158/jobs.json` and `cartes/runs/42815395158/logs/`.

### Job 129827071089

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T12:23:55Z, completed 2026-11-10T12:25:56Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129827071551

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T12:23:55Z, completed 2026-11-10T12:24:47Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42829023330

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T13:55:38Z. Last update: 2026-11-10T13:58:45Z. Latest attempt: 1.

Head: [`98bcc9597a8cfac760f1abc532d6f0da5cdf8205`](https://github.com/pu-shd/celeste-archive/commit/98bcc9597a8cfac760f1abc532d6f0da5cdf8205); original branch `ws/T12.3-about-lifecycle`.

Snapshot: `cartes/runs/42829023330/jobs.json` and `cartes/runs/42829023330/logs/`.

### Job 129873830483

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T13:55:42Z, completed 2026-11-10T13:56:31Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129873830970

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T13:55:42Z, completed 2026-11-10T13:58:44Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42829563185

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T13:59:08Z. Last update: 2026-11-10T14:02:27Z. Latest attempt: 1.

Head: [`dd1a02d6a816b937a5d075d84d2eeb3408fa3d53`](https://github.com/pu-shd/celeste-archive/commit/dd1a02d6a816b937a5d075d84d2eeb3408fa3d53); original branch `celeste`.

Snapshot: `cartes/runs/42829563185/jobs.json` and `cartes/runs/42829563185/logs/`.

### Job 129875751173

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T13:59:11Z, completed 2026-11-10T14:02:26Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129875751457

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T13:59:11Z, completed 2026-11-10T14:00:01Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42834041497

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T14:26:06Z. Last update: 2026-11-10T14:30:07Z. Latest attempt: 1.

Head: [`e46f93f444fe2f4494ba8281c011dbacf5d085a5`](https://github.com/pu-shd/celeste-archive/commit/e46f93f444fe2f4494ba8281c011dbacf5d085a5); original branch `ws/T13.4-celeste-handoff`.

Snapshot: `cartes/runs/42834041497/jobs.json` and `cartes/runs/42834041497/logs/`.

### Job 129891350139

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T14:26:10Z, completed 2026-11-10T14:30:02Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129891350616

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T14:26:10Z, completed 2026-11-10T14:27:04Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42834761840

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T14:30:27Z. Last update: 2026-11-10T14:33:59Z. Latest attempt: 1.

Head: [`1d005317b8ab7f7b3e774a2a72de8d5a26362f23`](https://github.com/pu-shd/celeste-archive/commit/1d005317b8ab7f7b3e774a2a72de8d5a26362f23); original branch `celeste`.

Snapshot: `cartes/runs/42834761840/jobs.json` and `cartes/runs/42834761840/logs/`.

### Job 129893911218

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T14:30:30Z, completed 2026-11-10T14:33:58Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129893911723

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T14:30:30Z, completed 2026-11-10T14:31:25Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42848822918

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T15:51:57Z. Last update: 2026-11-10T15:55:09Z. Latest attempt: 1.

Head: [`cbc91e76c6cbc3d0e88ed68c795ce14d2ae70cfc`](https://github.com/pu-shd/celeste-archive/commit/cbc91e76c6cbc3d0e88ed68c795ce14d2ae70cfc); original branch `ws/W15-upstream-tracking`.

Snapshot: `cartes/runs/42848822918/jobs.json` and `cartes/runs/42848822918/logs/`.

### Job 129943553386

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T15:52:03Z, completed 2026-11-10T15:55:08Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129943554094

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T15:52:04Z, completed 2026-11-10T15:52:58Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42848843494

Workflow: **upstream-check**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T15:52:05Z. Last update: 2026-11-10T15:52:25Z. Latest attempt: 1.

Head: [`cbc91e76c6cbc3d0e88ed68c795ce14d2ae70cfc`](https://github.com/pu-shd/celeste-archive/commit/cbc91e76c6cbc3d0e88ed68c795ce14d2ae70cfc); original branch `ws/W15-upstream-tracking`.

Snapshot: `cartes/runs/42848843494/jobs.json` and `cartes/runs/42848843494/logs/`.

### Job 129943615315

check; status `completed`, conclusion **success**; started 2026-11-10T15:52:09Z, completed 2026-11-10T15:52:24Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Record upstream status and open a fork-review issue if needed | completed | success |
| Run actions/upload-artifact&#64;cf430e030ddbb5b0abf93d22962f4752f3646cd9 | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42848929743

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T15:52:34Z. Last update: 2026-11-10T15:55:59Z. Latest attempt: 1.

Head: [`cbc91e76c6cbc3d0e88ed68c795ce14d2ae70cfc`](https://github.com/pu-shd/celeste-archive/commit/cbc91e76c6cbc3d0e88ed68c795ce14d2ae70cfc); original branch `ws/W15-upstream-tracking`.

Snapshot: `cartes/runs/42848929743/jobs.json` and `cartes/runs/42848929743/logs/`.

### Job 129943908283

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T15:52:38Z, completed 2026-11-10T15:53:30Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129943908860

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T15:52:38Z, completed 2026-11-10T15:55:59Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42854912127

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-10T16:28:41Z. Last update: 2026-11-10T16:29:46Z. Latest attempt: 1.

Head: [`ed781900c8ff1765620c38cd89f7703fda505a81`](https://github.com/pu-shd/celeste-archive/commit/ed781900c8ff1765620c38cd89f7703fda505a81); original branch `ws/W15-upstream-tracking`.

Snapshot: `cartes/runs/42854912127/jobs.json` and `cartes/runs/42854912127/logs/`.

### Job 129965221182

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T16:28:48Z, completed 2026-11-10T16:29:46Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129965221862

validate-inputs; status `completed`, conclusion **failure**; started 2026-11-10T16:28:48Z, completed 2026-11-10T16:29:01Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | failure |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42855805483

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-10T16:34:03Z. Last update: 2026-11-10T16:35:04Z. Latest attempt: 1.

Head: [`00e9e7b8ff677ff01abbc5ed50a19cfee0077271`](https://github.com/pu-shd/celeste-archive/commit/00e9e7b8ff677ff01abbc5ed50a19cfee0077271); original branch `ws/W15-upstream-tracking`.

Snapshot: `cartes/runs/42855805483/jobs.json` and `cartes/runs/42855805483/logs/`.

### Job 129968403401

validate-inputs; status `completed`, conclusion **failure**; started 2026-11-10T16:34:10Z, completed 2026-11-10T16:34:20Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | failure |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129968403737

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T16:34:10Z, completed 2026-11-10T16:35:04Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42856453605

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T16:37:52Z. Last update: 2026-11-10T16:40:39Z. Latest attempt: 1.

Head: [`31535f0eb4786deafebf015a71d1477f93aa3846`](https://github.com/pu-shd/celeste-archive/commit/31535f0eb4786deafebf015a71d1477f93aa3846); original branch `ws/W15-upstream-tracking`.

Snapshot: `cartes/runs/42856453605/jobs.json` and `cartes/runs/42856453605/logs/`.

### Job 129970698769

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T16:37:57Z, completed 2026-11-10T16:38:43Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129970699175

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T16:37:57Z, completed 2026-11-10T16:40:39Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42856536207

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-10T16:38:19Z. Last update: 2026-11-10T16:39:21Z. Latest attempt: 1.

Head: [`00e9e7b8ff677ff01abbc5ed50a19cfee0077271`](https://github.com/pu-shd/celeste-archive/commit/00e9e7b8ff677ff01abbc5ed50a19cfee0077271); original branch `ws/W15-upstream-tracking`.

Snapshot: `cartes/runs/42856536207/jobs.json` and `cartes/runs/42856536207/logs/`.

### Job 129970971366

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T16:38:23Z, completed 2026-11-10T16:39:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129970971898

validate-inputs; status `completed`, conclusion **failure**; started 2026-11-10T16:38:23Z, completed 2026-11-10T16:38:34Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | failure |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42857172964

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T16:41:59Z. Last update: 2026-11-10T18:06:48Z. Latest attempt: 2.

Head: [`c9d3307052845a643c6c07d97635d1aaf642435e`](https://github.com/pu-shd/celeste-archive/commit/c9d3307052845a643c6c07d97635d1aaf642435e); original branch `celeste`.

Snapshot: `cartes/runs/42857172964/jobs.json` and `cartes/runs/42857172964/logs/`.

### Job 129973263405

validate-inputs; status `completed`, conclusion **cancelled**; started 2026-11-10T16:42:02Z, completed 2026-11-10T16:44:21Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | cancelled |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129973263702

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T16:42:02Z, completed 2026-11-10T16:42:56Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130022718280

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T18:03:28Z, completed 2026-11-10T18:04:20Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130022718607

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T18:03:28Z, completed 2026-11-10T18:06:47Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

Earlier attempt 1: `run-42857172964-attempt-1.zip`, SHA256 `7d7974fceeba2687cf730a7120ab5358b4f3a6310330089ffd24f556192a8bab`, retained as an original ZIP on archive issue #61.

## Run 42857174769

Workflow: **upstream-check**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T16:41:59Z. Last update: 2026-11-10T16:42:16Z. Latest attempt: 1.

Head: [`c9d3307052845a643c6c07d97635d1aaf642435e`](https://github.com/pu-shd/celeste-archive/commit/c9d3307052845a643c6c07d97635d1aaf642435e); original branch `celeste`.

Snapshot: `cartes/runs/42857174769/jobs.json` and `cartes/runs/42857174769/logs/`.

### Job 129973294697

check; status `completed`, conclusion **success**; started 2026-11-10T16:42:05Z, completed 2026-11-10T16:42:15Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Record upstream status and open a fork-review issue if needed | completed | success |
| Run actions/upload-artifact&#64;cf430e030ddbb5b0abf93d22962f4752f3646cd9 | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42857537719

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T16:44:05Z. Last update: 2026-11-10T16:46:36Z. Latest attempt: 1.

Head: [`31535f0eb4786deafebf015a71d1477f93aa3846`](https://github.com/pu-shd/celeste-archive/commit/31535f0eb4786deafebf015a71d1477f93aa3846); original branch `ws/W15-upstream-tracking`.

Snapshot: `cartes/runs/42857537719/jobs.json` and `cartes/runs/42857537719/logs/`.

### Job 129974724287

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T16:44:24Z, completed 2026-11-10T16:45:18Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 129974725378

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T16:44:24Z, completed 2026-11-10T16:46:35Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42872447279

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T18:10:21Z. Last update: 2026-11-10T18:13:33Z. Latest attempt: 1.

Head: [`47207118cd40ee8bab5479dd1a759e188a4ac6fa`](https://github.com/pu-shd/celeste-archive/commit/47207118cd40ee8bab5479dd1a759e188a4ac6fa); original branch `ws/W15-evidence-handoff`.

Snapshot: `cartes/runs/42872447279/jobs.json` and `cartes/runs/42872447279/logs/`.

### Job 130026931743

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T18:10:24Z, completed 2026-11-10T18:13:32Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130026932151

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T18:10:25Z, completed 2026-11-10T18:11:23Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42872464465

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T18:10:26Z. Last update: 2026-11-10T18:12:42Z. Latest attempt: 1.

Head: [`47207118cd40ee8bab5479dd1a759e188a4ac6fa`](https://github.com/pu-shd/celeste-archive/commit/47207118cd40ee8bab5479dd1a759e188a4ac6fa); original branch `ws/W15-evidence-handoff`.

Snapshot: `cartes/runs/42872464465/jobs.json` and `cartes/runs/42872464465/logs/`.

### Job 130027001795

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T18:10:31Z, completed 2026-11-10T18:11:29Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130027002222

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T18:10:32Z, completed 2026-11-10T18:12:41Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42876116144

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T18:31:49Z. Last update: 2026-11-10T18:35:10Z. Latest attempt: 1.

Head: [`6ef5b3d825e14ea89aa6784948d5b061077968fa`](https://github.com/pu-shd/celeste-archive/commit/6ef5b3d825e14ea89aa6784948d5b061077968fa); original branch `ws/W15-evidence-handoff`.

Snapshot: `cartes/runs/42876116144/jobs.json` and `cartes/runs/42876116144/logs/`.

### Job 130039739597

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T18:31:52Z, completed 2026-11-10T18:35:09Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130039739858

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T18:31:52Z, completed 2026-11-10T18:32:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42876302887

Workflow: **checks**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T18:32:55Z. Last update: 2026-11-10T18:36:26Z. Latest attempt: 1.

Head: [`6ef5b3d825e14ea89aa6784948d5b061077968fa`](https://github.com/pu-shd/celeste-archive/commit/6ef5b3d825e14ea89aa6784948d5b061077968fa); original branch `ws/W15-evidence-handoff`.

Snapshot: `cartes/runs/42876302887/jobs.json` and `cartes/runs/42876302887/logs/`.

### Job 130040412392

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T18:33:00Z, completed 2026-11-10T18:36:25Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130040412924

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T18:33:00Z, completed 2026-11-10T18:33:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42876973330

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T18:36:50Z. Last update: 2026-11-10T18:40:03Z. Latest attempt: 1.

Head: [`28a814114158f1bb445525244390991852c704bd`](https://github.com/pu-shd/celeste-archive/commit/28a814114158f1bb445525244390991852c704bd); original branch `celeste`.

Snapshot: `cartes/runs/42876973330/jobs.json` and `cartes/runs/42876973330/logs/`.

### Job 130042745887

lint-and-test; status `completed`, conclusion **success**; started 2026-11-10T18:36:53Z, completed 2026-11-10T18:37:52Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130042746503

validate-inputs; status `completed`, conclusion **success**; started 2026-11-10T18:36:53Z, completed 2026-11-10T18:40:03Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42877054717

Workflow: **upstream-check**. Event: `workflow_dispatch`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-10T18:37:19Z. Last update: 2026-11-10T18:37:36Z. Latest attempt: 1.

Head: [`28a814114158f1bb445525244390991852c704bd`](https://github.com/pu-shd/celeste-archive/commit/28a814114158f1bb445525244390991852c704bd); original branch `celeste`.

Snapshot: `cartes/runs/42877054717/jobs.json` and `cartes/runs/42877054717/logs/`.

### Job 130043042527

check; status `completed`, conclusion **success**; started 2026-11-10T18:37:23Z, completed 2026-11-10T18:37:35Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Record upstream status and open a fork-review issue if needed | completed | success |
| Run actions/upload-artifact&#64;cf430e030ddbb5b0abf93d22962f4752f3646cd9 | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42944887534

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **failure**.

Created: 2026-11-11T02:16:33Z. Last update: 2026-11-11T02:17:38Z. Latest attempt: 1.

Head: [`18422705b116cf60d69922d828cb8522447bc484`](https://github.com/pu-shd/celeste-archive/commit/18422705b116cf60d69922d828cb8522447bc484); original branch `ws/T12.2-approved-icons`.

Snapshot: `cartes/runs/42944887534/jobs.json` and `cartes/runs/42944887534/logs/`.

### Job 130275189887

lint-and-test; status `completed`, conclusion **success**; started 2026-11-11T02:16:37Z, completed 2026-11-11T02:17:37Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130275190265

validate-inputs; status `completed`, conclusion **failure**; started 2026-11-11T02:16:37Z, completed 2026-11-11T02:16:46Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | failure |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | skipped |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42946265873

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-11T02:28:32Z. Last update: 2026-11-11T02:30:59Z. Latest attempt: 1.

Head: [`eca7d99f7cc3d679170b55638cfccbd09ac99ba4`](https://github.com/pu-shd/celeste-archive/commit/eca7d99f7cc3d679170b55638cfccbd09ac99ba4); original branch `ws/T12.2-approved-icons`.

Snapshot: `cartes/runs/42946265873/jobs.json` and `cartes/runs/42946265873/logs/`.

### Job 130279720578

validate-inputs; status `completed`, conclusion **success**; started 2026-11-11T02:28:36Z, completed 2026-11-11T02:30:58Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130279720896

lint-and-test; status `completed`, conclusion **success**; started 2026-11-11T02:28:36Z, completed 2026-11-11T02:29:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 42949240952

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-11T02:55:08Z. Last update: 2026-11-11T02:58:42Z. Latest attempt: 1.

Head: [`3decee702c92a1e7cd35922a050ce1317280a22a`](https://github.com/pu-shd/celeste-archive/commit/3decee702c92a1e7cd35922a050ce1317280a22a); original branch `ws/T12.2-approved-icons`.

Snapshot: `cartes/runs/42949240952/jobs.json` and `cartes/runs/42949240952/logs/`.

### Job 130289372185

lint-and-test; status `completed`, conclusion **success**; started 2026-11-11T02:55:10Z, completed 2026-11-11T02:56:24Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130289372491

validate-inputs; status `completed`, conclusion **success**; started 2026-11-11T02:55:10Z, completed 2026-11-11T02:58:42Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 43053990178

Workflow: **checks**. Event: `pull_request`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-11T16:00:34Z. Last update: 2026-11-11T16:02:54Z. Latest attempt: 1.

Head: [`b0d6c62ed3bb39a481c74e8d177399f68a6c194c`](https://github.com/pu-shd/celeste-archive/commit/b0d6c62ed3bb39a481c74e8d177399f68a6c194c); original branch `ws/T12.2-approved-icons`.

Snapshot: `cartes/runs/43053990178/jobs.json` and `cartes/runs/43053990178/logs/`.

### Job 130638430433

validate-inputs; status `completed`, conclusion **success**; started 2026-11-11T16:00:40Z, completed 2026-11-11T16:02:53Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130638430953

lint-and-test; status `completed`, conclusion **success**; started 2026-11-11T16:00:38Z, completed 2026-11-11T16:01:48Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

## Run 43054512802

Workflow: **checks**. Event: `push`. Status: `completed`. Conclusion: **success**.

Created: 2026-11-11T16:03:39Z. Last update: 2026-11-11T16:05:50Z. Latest attempt: 1.

Head: [`02690c62c574a2b499b383be0400b9ba53455235`](https://github.com/pu-shd/celeste-archive/commit/02690c62c574a2b499b383be0400b9ba53455235); original branch `celeste`.

Snapshot: `cartes/runs/43054512802/jobs.json` and `cartes/runs/43054512802/logs/`.

### Job 130640261819

lint-and-test; status `completed`, conclusion **success**; started 2026-11-11T16:03:43Z, completed 2026-11-11T16:04:51Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Provide docker-compose | completed | success |
| Container lint, type, and test suite | completed | success |
| Retain test results and reviewed upstream fixture | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |

### Job 130640262315

validate-inputs; status `completed`, conclusion **success**; started 2026-11-11T16:03:43Z, completed 2026-11-11T16:05:49Z.

| Step | Status | Conclusion |
| --- | --- | --- |
| Set up job | completed | success |
| Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Lockfiles are current | completed | success |
| Read-only private source access | completed | success |
| Fetch and verify pinned upstream inputs (nothing fetched is executed) | completed | success |
| Remove private source key | completed | success |
| Post Run astral-sh/setup-uv&#64;68559e99cc807c1eb7e9238fd43a15bba460eec2 | completed | success |
| Post Run actions/checkout&#64;3d3c42e5aac5ba805825da76410c181273ba90b1 | completed | success |
| Complete job | completed | success |
