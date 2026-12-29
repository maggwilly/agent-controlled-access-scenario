# customer-desk-tools

An MCP server whose tools are Camel routes. Two tools read the customer system, one writes to it. Each takes typed arguments and gives the agent a smaller model of the answer.

| tool | arguments | what it does |
|---|---|---|
| `get_customer` | `customerId` | reads one customer: name, e-mail address, phone, company, city |
| `list_customer_tasks` | `customerId`, `includeDone` | lists the tasks of one customer, the open ones unless `includeDone` is true |
| `create_customer_task` | `customerId`, `title` | opens a task for one customer and gives back the task created |

The server checks no token. Which caller may use which tool is set on the gateway that serves it, with one scope for the two reading tools and another for `create_customer_task`.

## What the agent gets

| case | answer |
|---|---|
| the customer exists | the data, reshaped by a JSONata mapping |
| no customer has this id | the sentence `No customer has the id <id>.` |
| `customerId` is not a positive number | the sentence `customerId must be a positive number.`, and no call is made |
| a required argument is missing | an error that names the argument |
| the customer system refuses, fails or cannot be reached | an error without detail; the cause is in the log |

Nothing of the agent's call is forwarded to the customer system: neither its headers nor its arguments, other than the id in the path and the title in the body.

## Files

Under `src/main/resources`, one file per route, all loaded by `camel.main.routes-include-pattern = classpath:routes/*.camel.yaml`.

| file | what it holds |
|---|---|
| `routes/route-ask-customer-system.camel.yaml` | route `ask-customer-system`: calls the customer system at the path and with the method the tool chose |
| `routes/tool-get-customer.camel.yaml` | tool `get_customer` |
| `routes/tool-list-customer-tasks.camel.yaml` | tool `list_customer_tasks` |
| `routes/tool-create-customer-task.camel.yaml` | tool `create_customer_task` |
| `mapping/*.jsonata` | the models given to the agent |
| `application.properties` | configuration, every value overridable per environment |

| property | default | what it is |
|---|---|---|
| `customers.api.url` | `http://customer-system-sim` | base URL of the customer system |
| `customers.api.timeout` | `3000` | ms before a call is abandoned |
| `customers.api.key` | none, read from `CUSTOMERS_API_KEY` | the key sent in `X-Api-Key`; the server does not start without it |
| `quarkus.mcp.server.http.root-path` | `/mcp` | path the MCP server answers at |

The server speaks MCP over streamable HTTP at `/mcp`: send `initialize`, then `tools/list` and `tools/call` with the `Mcp-Session-Id` the first answer gives.
