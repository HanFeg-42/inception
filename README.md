*This project has been created as part of the 42 curriculum by hfegrach.*

# Inception

## Description

### Project Overview

**Inception** is a system administration and Docker project from the 42 curriculum.

The goal of the project is to build a small infrastructure composed of several Docker containers, with each service having a specific responsibility.

The infrastructure consists of three main services:

* **NGINX** — the web server and HTTPS entry point.
* **WordPress + PHP-FPM** — the web application.
* **MariaDB** — the database used by WordPress.

The services run in separate containers and communicate through a dedicated Docker network.

The resulting architecture can be represented as:

```text
                         Client
                           │
                         HTTPS
                           │
                           ▼
                    ┌─────────────┐
                    │    NGINX    │
                    │    :443     │
                    └──────┬──────┘
                           │
                           │ FastCGI
                           ▼
                    ┌─────────────┐
                    │  WordPress  │
                    │  PHP-FPM    │
                    └──────┬──────┘
                           │
                           │ MySQL/MariaDB
                           ▼
                    ┌─────────────┐
                    │   MariaDB   │
                    └─────────────┘
```

The main purpose of the project is to learn how to create, configure, connect, and manage services using Docker while maintaining separation between the different components.

---

### Docker

Docker is used to containerize each service.

Instead of installing NGINX, WordPress, PHP-FPM, and MariaDB directly on the host operating system, each service is placed in its own container.

Each container is built from a dedicated Dockerfile.

This provides:

* Service isolation.
* Reproducible environments.
* Easier deployment.
* Independent service configuration.
* Easier rebuilding and maintenance.
* Controlled communication between services.

Docker Compose is used to define and manage the complete infrastructure.

The Compose configuration describes:

* The services.
* Their Docker images.
* Build instructions.
* Networks.
* Volumes.
* Environment variables.
* Secrets.
* Service dependencies.

---

### Sources Included in the Project

The project uses official base images and packages required to build the services.

The main components are:

* NGINX.
* WordPress.
* PHP-FPM.
* MariaDB.
* Alpine Linux.

The Dockerfiles install and configure the required software instead of relying on a preconfigured all-in-one application container.

This keeps each container focused on its intended service.

---

## Main Design Choices

### One Service Per Container

Each major service is placed in its own container.

```text
NGINX
  │
  ├── WordPress / PHP-FPM
  │
  └── MariaDB
```

This prevents unrelated services from being tightly coupled inside a single container.

For example, MariaDB can be rebuilt without rebuilding NGINX.

---

### NGINX as the Entry Point

NGINX is the only service exposed to the outside through port `443`.

It handles HTTPS connections and forwards PHP requests to the WordPress container through PHP-FPM.

MariaDB and PHP-FPM are not directly exposed to the host.

This reduces the number of externally accessible services.

---

### Dedicated Docker Network

The containers communicate through a dedicated Docker bridge network.

For example:

```text
nginx → wordpress → mariadb
```

Docker's internal DNS allows services to communicate using their service names instead of hard-coded IP addresses.

For example, WordPress can connect to:

```text
mariadb
```

rather than depending on a specific container IP.

---

## Required Comparisons

### Virtual Machines vs Docker

| Virtual Machines                                 | Docker                                                        |
| ------------------------------------------------ | ------------------------------------------------------------- |
| Virtualizes an entire machine                    | Containerizes applications/processes                          |
| Each VM normally has its own kernel              | Containers share the host kernel                              |
| Usually requires more resources                  | Generally lightweight                                         |
| Slower to start                                  | Usually starts very quickly                                   |
| Strong isolation through hardware virtualization | Process/filesystem/network isolation                          |
| Each VM contains a complete operating system     | Containers contain the application and its required userspace |

A virtual machine emulates or virtualizes a complete computer environment. It normally contains its own operating system and kernel.

Docker containers are lighter because they share the host Linux kernel while isolating processes, filesystems, networking, and other resources.

For this project, Docker is appropriate because the objective is to run several isolated services without requiring a complete operating system for every service.

---

### Secrets vs Environment Variables

Environment variables are convenient for passing configuration to containers.

For example:

```text
MYSQL_DATABASE
MYSQL_USER
DOMAIN_NAME
```

However, passwords and other sensitive information should not unnecessarily be exposed as ordinary environment variables.

Docker secrets provide a mechanism for making sensitive values available to a service as files.

Conceptually:

```text
Environment Variables
        │
        └── General configuration

Docker Secrets
        │
        └── Sensitive information
```

Therefore, environment variables are suitable for normal configuration, while secrets are more appropriate for passwords and other confidential values.

In this project, secrets are used for sensitive credentials where required by the subject.

---

### Docker Network vs Host Network

With a Docker network, containers have their own network namespace and communicate through Docker's networking system.

For example:

```text
nginx ───── Docker Network ───── wordpress
                                  │
                                  ▼
                               mariadb
```

The containers can communicate internally without exposing every service to the host.

With `network: host`, the container uses the host machine's network stack directly.

This reduces network isolation and makes the container more tightly coupled to the host's networking environment.

For this project, a dedicated Docker network is preferred because it provides:

* Network isolation.
* Service-to-service communication.
* Internal DNS.
* Better separation between the host and containers.
* Controlled exposure of ports.

The project therefore does not use host networking.

---

### Docker Volumes vs Bind Mounts

Both Docker volumes and bind mounts allow data to exist outside the writable layer of a container.

#### Docker Volume

A Docker volume is managed by Docker.

```text
Container
    │
    ▼
Docker Volume
    │
    ▼
Persistent Data
```

Advantages include:

* Managed by Docker.
* Easy to reuse between containers.
* Less dependent on the host's directory structure.
* Suitable for persistent application data.

#### Bind Mount

A bind mount maps a specific directory or file from the host into a container.

```text
Host Directory
      │
      ▼
Container
```

The host directly controls the location of the data.

Bind mounts are useful when the host needs direct access to the files.

For this project, Docker volumes are used for persistent WordPress and MariaDB data because these services need their data to survive container recreation.

---

## Project Structure

The project is organized approximately as follows:

```text
inception/
│
├── Makefile
├── README.md
├── DEV_DOC.md
├── USER_DOC.md
├── TODO.md
│
├── secrets/
│   ├── credentials.txt
│   ├── db_password.txt
│   └── db_root_password.txt
│
└── srcs/
    ├── docker-compose.yml
    │
    └── requirements/
        │
        ├── nginx/
        │   ├── Dockerfile
        │   └── conf/
        │       └── nginx.conf
        │
        ├── wordpress/
        │   ├── Dockerfile
        │   ├── conf/
        │   │   └── php.ini
        │   └── tools/
        │       └── setup.sh
        │
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── conf/
        │   │   └── my.cnf
        │   └── tools/
        │       └── setup.sh
        │
        └── bonus/
            │
            ├── adminer/
            │   └── Dockerfile
            │
            └── website/
                ├── Dockerfile
                ├── conf/
                │   └── default.conf
                └── html/
                    ├── index.html
                    └── style.css
```

The exact files may vary depending on the implementation.

---

## Instructions

### Requirements

The project requires:

* Linux environment or a suitable Linux virtual machine.
* Docker.
* Docker Compose / Docker Compose plugin.
* `make`.
* Git.

The project is intended to run on a Linux environment.

---

### Configuration

Before starting the project, configure the required environment variables in the `.env` file.

Typical configuration includes:

```text
DOMAIN_NAME
MYSQL_DATABASE
MYSQL_USER
```

Sensitive credentials are handled using the project's secret files.

Do not commit real passwords or other sensitive credentials to a public repository.

---

### Build and Start

From the root of the repository:

```bash
make
```

The Makefile builds the required Docker images and starts the infrastructure.

Alternatively, Docker Compose can be used directly:

```bash
docker compose -f srcs/docker-compose.yml up -d --build
```

---

### Stop the Project

To stop the containers:

```bash
make down
```

Or:

```bash
docker compose -f srcs/docker-compose.yml down
```

---

### Restart the Project

```bash
docker compose -f srcs/docker-compose.yml restart
```

Or stop and rebuild the infrastructure:

```bash
docker compose -f srcs/docker-compose.yml down
docker compose -f srcs/docker-compose.yml up -d --build
```

---

### Check Running Containers

```bash
docker ps
```

The expected services are:

```text
nginx
wordpress
mariadb
```

---

### View Logs

To inspect a service:

```bash
docker logs nginx
```

```bash
docker logs wordpress
```

```bash
docker logs mariadb
```

To follow logs:

```bash
docker logs -f <container_name>
```

---

### Access a Container

To open a shell inside a container:

```bash
docker exec -it <container_name> sh
```

For example:

```bash
docker exec -it mariadb sh
```

---

### Check the Docker Network

```bash
docker network ls
```

To inspect the network:

```bash
docker network inspect <network_name>
```

This can be used to verify that the NGINX, WordPress, and MariaDB containers are connected to the same network.

---

### Check Volumes

```bash
docker volume ls
```

Volumes are used to keep important WordPress and MariaDB data persistent when containers are recreated.

---

## Accessing the Website

Once the infrastructure is running, the website can be accessed through the configured domain name using HTTPS.

For example:

```text
https://<your-domain>/
```

The exact domain depends on the configuration used in the `.env` file and the `/etc/hosts` configuration of the machine.

---

## Resources

### Official Documentation

* Docker documentation: https://docs.docker.com/
* Docker Compose documentation: https://docs.docker.com/compose/
* Docker volumes: https://docs.docker.com/engine/storage/volumes/
* Docker networking: https://docs.docker.com/engine/network/
* Docker secrets: https://docs.docker.com/engine/swarm/secrets/
* NGINX documentation: https://nginx.org/en/docs/
* WordPress documentation: https://developer.wordpress.org/
* MariaDB documentation: https://mariadb.com/docs/
* PHP documentation: https://www.php.net/docs.php
* PHP-FPM documentation: https://www.php.net/manual/en/install.fpm.php
* Alpine Linux documentation: https://docs.alpinelinux.org/

### Additional Topics

The following topics were useful for understanding the project:

* Linux namespaces.
* Linux control groups (cgroups).
* Container isolation.
* Docker networking.
* Persistent storage.
* Reverse proxies.
* HTTPS and TLS.
* FastCGI.
* PHP-FPM.
* Database administration.

---

## AI Usage

AI tools were used as a learning and development aid during this project.

AI was used for tasks including:

* Explaining Docker and container concepts.
* Explaining Docker Compose configuration.
* Understanding Docker networks and volumes.
* Understanding the relationship between NGINX, PHP-FPM, WordPress, and MariaDB.
* Helping troubleshoot Docker build and runtime errors.
* Explaining configuration errors and container logs.
* Providing explanations of Linux and Docker commands.
* Helping structure and review project documentation.

AI-generated suggestions were not treated as a replacement for understanding the project. Commands, configurations, and solutions were tested and adapted to the project's requirements.

The final implementation and configuration choices were reviewed and integrated into the project by the author.

---

## Technical Summary

The final infrastructure follows these principles:

```text
                     HTTPS :443
                          │
                          ▼
                    ┌───────────┐
                    │   NGINX   │
                    └─────┬─────┘
                          │
                    Docker Network
                          │
                    ┌─────▼─────┐
                    │ WordPress │
                    │ PHP-FPM   │
                    └─────┬─────┘
                          │
                    Docker Network
                          │
                    ┌─────▼─────┐
                    │  MariaDB  │
                    └───────────┘

                  Persistent Volumes
                    │           │
                    ▼           ▼
               WordPress     MariaDB
                  Data          Data
```

The architecture separates responsibilities between services, uses Docker networking for internal communication, persistent volumes for important data, HTTPS for external access, and secrets for sensitive credentials.
