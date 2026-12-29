# Reference scenario for an agent with controlled access

Reference scenario. The systems and the data are fictitious.

An agent reads customers and opens follow-up tasks through three tools. Each tool is an Apache Camel route, the agent never holds the key of the customer system, and the answers are cut down to what it needs.

The scenario is described in [Giving an agent controlled access to company data](https://blog.rmia.io/giving-an-agent-controlled-access-to-company-data/) and, in French, in [Donner à un agent un accès contrôlé aux données de l'entreprise](https://blog.rmia.io/fr/donner-a-un-agent-un-acces-controle-aux-donnees/).

![The agent goes through the AI gateway to the tool server; the tool server calls the simulated customer system](schema/agent-controlled-access.en.drawio.svg)

This repository holds the tool server and the simulated customer system, and runs them on one machine. The gateway of the diagram, which decides which caller may use which tool, is not part of it and was not run.

## Contents

| Folder | Content |
|---|---|
| `projects/customer-desk-tools/` | the tool server: `get_customer`, `list_customer_tasks`, `create_customer_task` |
| `projects/customer-system-sim/` | the simulated customer system: two invented customers, their tasks, a task creation that keeps nothing |
| `run-local.sh` | starts both projects once they are built, sends the calls, stops everything |
| `local-run.txt` | the output of the run of 29 December 2026 |
| `schema/` | the diagram, in English and in French, with its draw.io source |

Each project has its own README, with its tools or its calls, and its settings. Both were made from templates, and the `artifactId` of each `pom.xml` is still the name of its template.

## What you need

- a JDK and Maven (the run used OpenJDK 21 and Maven 3.9.9);
- `bash`, `curl` and `openssl`;
- ports 8080, 8090, 9881 and 9882 free on the machine.

## Start

```bash
for project in customer-system-sim customer-desk-tools; do
  mvn -q -B -f projects/$project/pom.xml package -DskipTests
done

bash run-local.sh
```

The script generates a random key for the customer system, hands it to both projects through their environment, and never prints it. Nothing is written but the two logs, in `.run/`, or in the folder given as first argument.

Do not write a real key in a file.

## What the run shows

| Call | What the agent gets | What the customer system received |
|---|---|---|
| list the tools | three tools | nothing |
| read customer 1 | name, e-mail address, phone, company, city | one read |
| list the tasks of customer 1 | the open task; both tasks with `includeDone` | one read per call |
| open a task for customer 2 | the task created | one creation |
| read, list or open for customer 9, who does not exist | the sentence `No customer has the id 9.` | one call each |
| an id of `abc`, `1/../2` or `-1` | the sentence `customerId must be a positive number.` | nothing |
| a required argument is missing | an error that names the argument | nothing |
| the tool server presents a wrong key | an error without detail | one refused call |
| the customer system is stopped | an error without detail | nothing |

The last two cases are logged by the tool server as `customer-system.failed` and `customer-system.unreachable`.

## What was run

The script ran on 29 December 2026 on a local machine, with Camel 4.22.0 on Quarkus 3.39.1, and gave the output kept in `local-run.txt`. Nothing here was deployed on RMIA Platform, and no call went through a gateway.

## Licence

MIT, see [LICENSE](LICENSE).
