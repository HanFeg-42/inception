# User Documentation

## 1. Overview

The Inception project is a Docker-based web infrastructure composed of several services working together to provide a complete WordPress website.

The stack provides the following services:

* **NGINX** — Web server and reverse proxy. It is the public entry point of the infrastructure and handles HTTPS connections.
* **WordPress** — Content management system used to create and manage the website.
* **MariaDB** — Database server used by WordPress to store website data.
* **Docker network** — Allows the containers to communicate with each other without exposing internal services directly to the host.

The general architecture is:

```text
                    HTTPS
                      │
                      ▼
               ┌─────────────┐
               │    NGINX    │
               │   :443      │
               └──────┬──────┘
                      │
                      ▼
               ┌─────────────┐
               │  WordPress  │
               │    PHP      │
               └──────┬──────┘
                      │
                      ▼
               ┌─────────────┐
               │   MariaDB   │
               │  Database   │
               └─────────────┘
```

Only NGINX is directly accessible from outside the Docker network.

---

## 2. Starting the Project

Make sure Docker and Docker Compose are installed and working.

From the root of the repository, run:

```bash
make
```

The Makefile builds the required Docker images, creates the containers and starts the infrastructure.

You can also use Docker Compose directly:

```bash
docker compose -f srcs/docker-compose.yml up -d --build
```

To see the containers currently running:

```bash
docker ps
```

You should see containers corresponding to:

* NGINX
* WordPress
* MariaDB

---

## 3. Stopping the Project

To stop the containers without deleting them:

```bash
make down
```

or:

```bash
docker compose -f srcs/docker-compose.yml down
```

To stop the project and remove its containers and networks:

```bash
docker compose -f srcs/docker-compose.yml down
```

Persistent data stored in Docker volumes is not removed by this command.

To remove the containers, networks and volumes, use the project's Makefile cleanup target if available:

```bash
make fclean
```

Be careful with this command because removing volumes can delete persistent WordPress and database data.

---

## 4. Accessing the Website

The website is served through NGINX using HTTPS.

Open a browser and access:

```text
https://hfegrach.42.fr
```

For a local installation, the domain configured in the project can normally be mapped to `127.0.0.1` in `/etc/hosts`.

For example:

```text
127.0.0.1 hfegrach.42.fr
```

The exact domain name is defined by the project configuration and environment variables.

Because the project uses HTTPS with a self-signed certificate, the browser may display a security warning. This is expected for a local development environment.

---

## 5. Accessing the WordPress Administration Panel

The WordPress administration panel is available at:

```text
https://hfegrach.42.fr/wp-admin/
```

Log in using the WordPress administrator credentials configured for the project.

The administrator account is different from the MariaDB database account.

---

## 6. Credentials

The project uses several types of credentials.

### WordPress administrator credentials

These credentials are used to access:

```text
https://hfegrach.42.fr/wp-admin/
```

### WordPress database user

This account is used by WordPress to communicate with MariaDB.

It is not the same account as the WordPress administrator.

### MariaDB root credentials

The MariaDB root account is used for database administration.

### Where credentials are stored

Credentials and other environment-specific configuration values should be stored in the project's environment configuration, for example:

```text
srcs/.env
```

The `.env` file must not be committed to Git if it contains real passwords or other sensitive information.

A safe repository should contain an example configuration such as:

```text
srcs/.env.example
```

with placeholder values instead of real secrets.

---

## 7. Checking That the Services Are Running

First, check the running containers:

```bash
docker ps
```

Each required service should have a running container.

To see all containers, including stopped ones:

```bash
docker ps -a
```

---

## 8. Checking Container Logs

To inspect NGINX logs:

```bash
docker logs nginx
```

To inspect WordPress logs:

```bash
docker logs wordpress
```

To inspect MariaDB logs:

```bash
docker logs mariadb
```

The exact container names depend on the names defined in `docker-compose.yml`.

You can also follow logs in real time:

```bash
docker logs -f nginx
```

---

## 9. Checking the Docker Network

List Docker networks:

```bash
docker network ls
```

Inspect the project's network:

```bash
docker network inspect <network_name>
```

The NGINX, WordPress and MariaDB containers should be connected to the project's Docker network.

---

## 10. Checking Persistent Storage

List Docker volumes:

```bash
docker volume ls
```

The project should have persistent volumes for important data such as:

* WordPress website files
* MariaDB database files

These volumes allow the data to survive when containers are stopped or recreated.

For example:

```bash
docker compose -f srcs/docker-compose.yml down
```

does not normally delete named volumes.

---

## 11. Basic Troubleshooting

### Containers are not running

Check:

```bash
docker ps -a
```

Then inspect the logs:

```bash
docker logs <container_name>
```

### Website cannot be accessed

Check:

```bash
docker ps
```

Then verify that NGINX is running and that the required port is exposed.

Check NGINX logs:

```bash
docker logs nginx
```

Also verify the domain configuration in `/etc/hosts` if a local domain is being used.

### WordPress cannot connect to MariaDB

Check that both containers are running:

```bash
docker ps
```

Then inspect their logs:

```bash
docker logs wordpress
docker logs mariadb
```

Verify that the database credentials configured for WordPress match the credentials configured for MariaDB.

### Data disappeared after rebuilding

Check that the project's named volumes still exist:

```bash
docker volume ls
```

Avoid using commands that remove volumes unless you intentionally want to delete persistent data.

---

## 12. Useful Commands

Check running containers:

```bash
docker ps
```

Check all containers:

```bash
docker ps -a
```

View logs:

```bash
docker logs <container>
```

Enter a container:

```bash
docker exec -it <container> sh
```

List Docker volumes:

```bash
docker volume ls
```

List Docker networks:

```bash
docker network ls
```

Stop the project:

```bash
make down
```

Start/build the project:

```bash
make
```

Clean the project:

```bash
make fclean
```

Always check the Makefile in the repository because the exact cleanup behavior depends on how the project's targets were implemented.
