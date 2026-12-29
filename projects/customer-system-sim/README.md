# customer-system-sim

A simulated customer system, for trials: two invented customers, their tasks, and a task creation that keeps nothing. It stands in for the system the tools of `customer-desk-tools` call.

Every call must carry the key in the `X-Api-Key` header. Without it the answer is 401.

| call | answer |
|---|---|
| `GET /users/{id}` | 200 and the customer, for ids 1 and 2; 404 otherwise |
| `GET /users/{id}/todos` | 200 and the tasks of the customer; 404 for an unknown customer |
| `POST /users/{id}/todos` with `{"title": "..."}` | 201 and the task, always with the id 9001; 404 for an unknown customer |

Nothing is stored: a task created is not listed afterwards. The key is compared as plain text, which is enough for invented data and is no model for a real system.

| property | default | what it is |
|---|---|---|
| `sim.key` | none, read from `SIM_API_KEY` | the key callers must present; the system does not start without it |

The routes are in `src/main/resources/routes/customer-system.camel.yaml`.
