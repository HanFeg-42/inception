# Developer Documentation

## 1. Project Overview

This project builds a small web infrastructure using Docker Compose.

The infrastructure is composed of three main services:

```text
NGINX
  │
  ▼
WordPress + PHP-FPM
  │
  ▼
MariaDB
```

Each service runs in its own Docker container.

The containers communicate through a dedicated Docker network, while persistent application and database data are stored in Docker volumes.

The project is designed so that the services can be built and launched from a clean environment using the provided Makefile.

---

## 2. Prerequisites

Before building the project, install the following tools:

* Docker
* Docker Compose
* Make
* Git

Verify the installations:

```bash
docker --version
docker compose version
make --version
git --version
```

The Docker daemon must be running.

Test Docker with:

```bash
docker run hello-world
```

---

## 3. Repository Structure

The project should have a structure similar to:

```text
.
├── Makefile
├── README.md
├── DEV_DOC.md
├── USER_DOC.md
├── TODO.md
├── secrets/
│   ├── credentials.txt
│   ├── db_password.txt
│   └── db_root_password.txt
└── srcs/
    ├── docker-compose.yml
    └── requirements/
        ├── nginx/
        │   ├── Dockerfile
        │   └── conf/
        │       └── nginx.conf
        ├── wordpress/
        │   ├── Dockerfile
        │   ├── conf/
        │   │   └── php.ini
        │   └── tools/
        │       └── setup.sh
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── conf/
        │   │   └── my.cnf
        │   └── tools/
        │       └── setup.sh
        └── bonus/
            ├── adminer/
            │   └── Dockerfile
            └── website/
                ├── Dockerfile
                ├── conf/
                │   └── default.conf
                └── html/
                    ├── index.html
                    └── style.css
```

The exact structure may vary depending on the implementation.

---

## 4. Configuration Files

The main Docker Compose configuration is:

```text
srcs/docker-compose.yml
```

It defines:

* The services
* Networks
* Volumes
* Build contexts
* Environment variables
* Port mappings
* Container dependencies

Each service has its own Dockerfile.

For example:

```text
srcs/requirements/nginx/Dockerfile
srcs/requirements/wordpress/Dockerfile
srcs/requirements/mariadb/Dockerfile
```

The NGINX configuration defines how incoming HTTPS requests are handled.

The WordPress configuration defines the PHP-FPM and WordPress environment.

The MariaDB configuration defines the database service.

---

## 5. Environment Variables and Secrets

Environment-specific values should be stored in:

```text
srcs/.env
```

Typical values include:

```text
DOMAIN_NAME=
MYSQL_DATABASE=
MYSQL_USER=
MYSQL_PASSWORD=
MYSQL_ROOT_PASSWORD=
WP_ADMIN_USER=
WP_ADMIN_PASSWORD=
```

The exact variable names must match those used by the project's `docker-compose.yml` and scripts.

### Important

Do not commit real passwords or private credentials to Git.

The repository can contain:

```text
srcs/.env.example
```

containing placeholders:

```text
MYSQL_PASSWORD=change_me
MYSQL_ROOT_PASSWORD=change_me
WP_ADMIN_PASSWORD=change_me
```

The developer should create the real `.env` file locally.

---

## 6. Domain Configuration

For a local installation, the configured domain must resolve to the local machine.

Edit:

```bash
sudo nano /etc/hosts
```

Add an entry similar to:

```text
127.0.0.1 hfegrach.42.fr
```

The domain must correspond to the value configured in the project's environment variables and NGINX configuration.

---

## 7. Building the Project

From the repository root:

```bash
make
```

The Makefile should invoke Docker Compose to build and start the infrastructure.

To explicitly build and start the project with Docker Compose:

```bash
docker compose -f srcs/docker-compose.yml up -d --build
```

The `--build` option forces Docker to rebuild images when necessary.

---

## 8. Starting and Stopping the Infrastructure

Start the infrastructure:

```bash
docker compose -f srcs/docker-compose.yml up -d
```

Start and rebuild:

```bash
docker compose -f srcs/docker-compose.yml up -d --build
```

Stop the containers:

```bash
docker compose -f srcs/docker-compose.yml down
```

Follow the service logs:

```bash
docker compose -f srcs/docker-compose.yml logs -f
```

Follow logs for one service:

```bash
docker compose -f srcs/docker-compose.yml logs -f nginx
```

---

## 9. Container Management

List running containers:

```bash
docker ps
```

List all containers:

```bash
docker ps -a
```

Enter a running container:

```bash
docker exec -it <container_name> sh
```

For example:

```bash
docker exec -it mariadb sh
```

Execute a command without opening an interactive shell:

```bash
docker exec <container_name> <command>
```

Restart a container:

```bash
docker restart <container_name>
```

Stop a container:

```bash
docker stop <container_name>
```

Start a stopped container:

```bash
docker start <container_name>
```

---

## 10. Docker Compose Management

List the services:

```bash
docker compose -f srcs/docker-compose.yml ps
```

Display the Compose configuration:

```bash
docker compose -f srcs/docker-compose.yml config
```

Rebuild a specific service:

```bash
docker compose -f srcs/docker-compose.yml build <service>
```

Restart a service:

```bash
docker compose -f srcs/docker-compose.yml restart <service>
```

View logs:

```bash
docker compose -f srcs/docker-compose.yml logs <service>
```

---

## 11. Docker Volumes

The project uses Docker named volumes to persist important data.

List volumes:

```bash
docker volume ls
```

Inspect a volume:

```bash
docker volume inspect <volume_name>
```

The important persistent data includes:

### WordPress volume

Stores WordPress website data such as:

* WordPress core files
* Plugins
* Themes
* Uploaded media
* Other WordPress files

### MariaDB volume

Stores the MariaDB database files.

This includes the WordPress database and its tables.

The exact volume names are defined in:

```text
srcs/docker-compose.yml
```

---

## 12. Data Persistence

Containers are designed to be replaceable.

For example:

```bash
docker compose -f srcs/docker-compose.yml down
```

removes the containers, but named volumes normally remain.

Starting the project again:

```bash
docker compose -f srcs/docker-compose.yml up -d
```

allows the new containers to use the existing persistent data.

This is important because the database should not disappear whenever a container is recreated.

### Warning

Commands that explicitly remove volumes can permanently delete project data.

For example:

```bash
docker compose -f srcs/docker-compose.yml down -v
```

removes the Compose-managed volumes.

Only use this when you intentionally want to reset the project's persistent data.

---

## 13. Networks

The services communicate through a Docker network defined in:

```text
srcs/docker-compose.yml
```

Check available networks:

```bash
docker network ls
```

Inspect the project network:

```bash
docker network inspect <network_name>
```

Inside the Docker network, services can communicate using their Compose service names.

For example, WordPress can connect to MariaDB using the MariaDB service name rather than the host machine's IP address.

---

## 14. Testing the Infrastructure

First check that all containers are running:

```bash
docker compose -f srcs/docker-compose.yml ps
```

Then check the logs:

```bash
docker compose -f srcs/docker-compose.yml logs
```

Test the website:

```bash
curl -k https://hfegrach.42.fr
```

The `-k` option allows curl to connect when the HTTPS certificate is self-signed.

You can also test the HTTPS connection with:

```bash
curl -vk https://hfegrach.42.fr
```

The verbose output can help identify TLS, connection, or HTTP problems.

---

## 15. Testing Individual Services

### NGINX

Check the NGINX container:

```bash
docker exec -it nginx sh
```

Inside the container, inspect the configuration:

```bash
nginx -t
```

This checks whether the NGINX configuration is syntactically valid.

---

### WordPress

Check the WordPress container:

```bash
docker exec -it wordpress sh
```

Inspect the running PHP-FPM process and relevant WordPress files.

Check its logs:

```bash
docker logs wordpress
```

---

### MariaDB

Enter the MariaDB container:

```bash
docker exec -it mariadb sh
```

Connect to MariaDB using the configured database user:

```bash
mariadb -u <database_user> -p
```

Enter the password when prompted.

You can then inspect the databases:

```sql
SHOW DATABASES;
```

Select the WordPress database:

```sql
USE <database_name>;
```

List its tables:

```sql
SHOW TABLES;
```

Exit MariaDB:

```sql
EXIT;
```

Then exit the container:

```bash
exit
```

---

## 16. Rebuilding After Configuration Changes

After modifying a Dockerfile, Compose configuration, or build-related configuration, rebuild the affected service.

For the complete project:

```bash
docker compose -f srcs/docker-compose.yml up -d --build
```

Or use:

```bash
make
```

depending on the Makefile implementation.

If a configuration change does not appear to take effect, verify that the new image was actually rebuilt.

You can inspect the images with:

```bash
docker images
```

---

## 17. Complete Clean-up

To stop and remove the project's containers and network:

```bash
docker compose -f srcs/docker-compose.yml down
```

To also remove the project's volumes:

```bash
docker compose -f srcs/docker-compose.yml down -v
```

The project's Makefile may provide a complete cleanup target:

```bash
make fclean
```

Before using a command that removes volumes, make sure that persistent WordPress and MariaDB data is backed up if it is important.

---

## 18. Development Workflow

A typical development workflow is:

```text
1. Clone the repository
       ↓
2. Configure srcs/.env
       ↓
3. Configure /etc/hosts
       ↓
4. Build the images
       ↓
5. Start the containers
       ↓
6. Check container status
       ↓
7. Check logs
       ↓
8. Test HTTPS / WordPress
       ↓
9. Modify configuration or source files
       ↓
10. Rebuild when necessary
```

Useful commands during development:

```bash
make
docker compose -f srcs/docker-compose.yml ps
docker compose -f srcs/docker-compose.yml logs -f
docker volume ls
docker network ls
docker ps
```

---

## 19. Important Files for Developers

The most important files to understand are:

| File                      | Purpose                                                 |
| ------------------------- | ------------------------------------------------------- |
| `Makefile`                | Builds, starts, stops and cleans the project            |
| `srcs/docker-compose.yml` | Defines the complete Docker infrastructure              |
| `srcs/.env`               | Contains environment-specific configuration and secrets |
| `nginx/Dockerfile`        | Builds the NGINX image                                  |
| `nginx` configuration     | Configures HTTPS and request handling                   |
| `wordpress/Dockerfile`    | Builds the WordPress/PHP-FPM image                      |
| `mariadb/Dockerfile`      | Builds the MariaDB image                                |
| MariaDB configuration     | Configures the database server                          |

The exact paths depend on the final repository structure.

---

## 20. Data and Persistence Summary

The project separates **application containers** from **persistent data**.

```text
Docker Containers
│
├── NGINX
├── WordPress
└── MariaDB
        │
        └── Docker Volumes
             ├── WordPress data
             └── MariaDB data
```

Containers can be recreated without intentionally losing persistent data because the important data is stored in named volumes.

The Docker Compose file is therefore responsible for connecting:

* Containers
* Networks
* Volumes
* Environment variables

This separation makes the infrastructure easier to rebuild and manage.
