# Inception 评审自测清单（从 Simple setup 开始）

登录名: `jili`　域名: `jili.42.fr`
所有命令建议在 **VM 内部终端**里跑（不是 Windows 主机）。

---

## run this command in the terminal :
"docker stop $(docker ps -qa); docker rm $(docker ps -qa); docker rmi -f $(docker images -qa); docker volume rm $(docker volume ls -q); docker network rm $(docker network ls -q) 2>/dev/null"

## Test

### PID 1 
docker exec mariadb cat /proc/1/cmdline | tr '\0' ' '; echo

docker exec wordpress cat /proc/1/cmdline | tr '\0' ' '; echo

docker exec nginx cat /proc/1/cmdline | tr '\0' ' '; echo

### Ensure that NGINX can be accessed by port 443 only
in VM 
curl -Ik https://jili.42.fr/ -> HTTP/2 200
curl -Ik https://127.0.0.1/

curl -Ik http://jili.42.fr:80/  -> Connection refused
curl -Ik http://jili.42.fr:9000/  -> Connection refused
curl -Ik http://jili.42.fr:3306/   -> Connection refused

### Ensure that a SSL/TLS certificate is used
curl -vk https://127.0.0.1/ 2>&1 | grep -i "SSL connection\|subject:\|issuer:"

## Simple setup

### 1. NGINX 只能通过 443 访问，能正常打开页面

```sh
docker compose -f srcs/docker-compose.yml ps
```
确认只有 nginx 有 `443->443` 的端口映射，wordpress/mariadb 没有任何 `PORTS`。

```sh
curl -Ik https://127.0.0.1/
curl -Ik http://127.0.0.1:80/
curl -Ik http://127.0.0.1:9000/
curl -Ik http://127.0.0.1:3306/
```
第一条应该 200，后面三条应该连接失败（`Connection refused`）。

浏览器打开：`https://jili.42.fr`

### 2. 确认使用了 SSL/TLS 证书

```sh
curl -vk https://127.0.0.1/ 2>&1 | grep -i "SSL connection\|subject:\|issuer:"
```

```sh
openssl s_client -connect 127.0.0.1:443 -servername jili.42.fr </dev/null
```
确认输出里有 `Protocol: TLSv1.2` 或 `TLSv1.3`，以及证书 subject 是 `jili.42.fr`。

### 3. WordPress 正确安装配置（不是安装向导页），且 http 打不开

浏览器打开 `https://jili.42.fr` → 应该直接看到网站首页，**不是** "Welcome / 安装" 那个 WordPress 初始安装页。

```sh
curl -Ik http://jili.42.fr/
```
应该失败/连接不上（因为只开了 443，没有 80）。

---

## Docker Basics

### 1. 每个服务一个 Dockerfile，且不为空

```sh
ls -la srcs/requirements/mariadb/Dockerfile
ls -la srcs/requirements/nginx/Dockerfile
ls -la srcs/requirements/wordpress/Dockerfile
cat srcs/requirements/mariadb/Dockerfile
cat srcs/requirements/nginx/Dockerfile
cat srcs/requirements/wordpress/Dockerfile
```

### 2. 自己写的 Dockerfile，没有用 DockerHub 现成镜像

口述：三个 Dockerfile 都是 `FROM debian:12` 自己一步步 apt-get 装的，没有直接拉别人做好的 `wordpress`/`nginx`/`mariadb` 官方镜像。

### 3. 基础镜像是倒数第二个稳定版 Alpine/Debian

```sh
grep -n "^FROM" srcs/requirements/*/Dockerfile
```
应该三个都是 `FROM debian:12`。

### 4. image 名字要跟服务名一致

```sh
docker images | grep -E "mariadb|nginx|wordpress"
```
确认镜像名是 `mariadb`、`nginx`、`wordpress`（对应 `docker-compose.yml` 里的 `image:` 字段）。

```sh
cat srcs/docker-compose.yml | grep -A1 "image:"
```

### 5. Makefile 通过 docker compose 把所有服务跑起来，没有 crash

```sh
make
docker compose -f srcs/docker-compose.yml ps
```
三个容器都应该是 `Up`/`running` 状态，没有 `Restarting` 或 `Exited`。

---

## Docker Network

### 1. docker-compose.yml 里有自定义网络，docker network ls 能看到

```sh
cat srcs/docker-compose.yml | grep -A3 "^networks:"
```

```sh
docker network ls
```
应该能看到一个叫 `srcs_inception`（或类似前缀）的网络。

### 2. 口述解释

> "我在 docker-compose.yml 里定义了一个自定义 bridge 网络，三个容器都加入这个网络，彼此之间通过服务名（比如 wordpress、mariadb）互相访问，不需要知道对方的 IP。这样比 host 网络更安全，容器之间是隔离的，只有 NGINX 的 443 端口暴露给宿主机。"

---

## NGINX with SSL/TLS

```sh
cat srcs/requirements/nginx/Dockerfile
docker compose -f srcs/docker-compose.yml ps nginx
```

```sh
curl -Ik http://127.0.0.1:80/        # 应该连不上
```

浏览器打开 `https://jili.42.fr`，应该看到证书警告（自签名证书是允许的），接受后应该看到 WordPress 网站（不是安装页）。

```sh
openssl s_client -connect 127.0.0.1:443 </dev/null 2>&1 | grep "Protocol"
```
确认显示 `TLSv1.2` 或 `TLSv1.3`。

---

## WordPress with php-fpm and its volume

```sh
cat srcs/requirements/wordpress/Dockerfile
grep -i nginx srcs/requirements/wordpress/Dockerfile   # 应该没有任何输出
docker compose -f srcs/docker-compose.yml ps wordpress
```

```sh
docker volume ls
docker volume inspect srcs_wp_data
```
输出的 `Mountpoint` 应该包含 `/home/jili/data/wordpress`。

浏览器操作：
1. 用 `jili_editor`（非管理员用户）登录，发一条评论
2. 用 `jili_boss`（管理员，用户名不含 admin）登录后台 `https://jili.42.fr/wp-admin`
3. 编辑一个页面，保存后回到前台确认改动生效

---

## MariaDB and its volume

```sh
cat srcs/requirements/mariadb/Dockerfile
grep -i nginx srcs/requirements/mariadb/Dockerfile   # 应该没有任何输出
docker compose -f srcs/docker-compose.yml ps mariadb
```

```sh
docker volume ls
docker volume inspect srcs_db_data
```
输出的 `Mountpoint` 应该包含 `/home/jili/data/db`。

登录数据库并确认非空：

```sh
docker exec -it mariadb mysql -u root -p"$(cat secrets/db_root_password.txt)" -e "USE wordpress; SHOW TABLES; SELECT COUNT(*) FROM wp_users;"
```

口述："我用 root 账号，密码存在 secrets/db_root_password.txt 里，通过 socket/密码登录，wordpress 库里能看到 wp_users、wp_posts 这些表，说明数据库不是空的。"

---

## Persistence!

```sh
sudo reboot
```

重启后重新进入 VM：

```sh
cd ~/inception   # 或你的项目路径
make
docker compose -f srcs/docker-compose.yml ps
```

浏览器打开 `https://jili.42.fr`，确认之前编辑过的页面、发过的评论都还在。

---

## Configuration modification

评审会现场指定改一个服务的端口，例如把 NGINX 从 443 改成其他端口（如 8443）：

```sh
# 1. 改 docker-compose.yml 里 nginx 的 ports
#    "443:443"  →  "8443:443"

# 2. 重新构建并重启
docker compose down
docker compose up --build -d
docker compose ps        # 确认Up
curl -k https://localhost:8443   # 确认能访问

# 改 wordpress的端口：

sudo ss -tulpn | grep 9001 

grep -rn "9000" srcs/

cd srcs
docker compose down
docker compose up --build -d
docker compose ps

docker compose logs wordpress   # 看php-fpm有没有报错启动失败
docker compose logs nginx       # 看nginx有没有connection refused之类的报错

# 改 mariadb 的端口呢
sudo ss -tulpn | grep 3307

# 第1步：确认端口没被占用
bash
sudo ss -tulpn | grep 3307

没有输出 = 端口可用，继续下一步。

# 第2步：改 my.cnf（加一行 port）
bash
nano requirements/mariadb/conf/my.cnf

在 [mysqld] 下面加一行：

ini
port = 3307
# 第3步：改 docker-compose.yml（wordpress 的 environment 加一行）
bash
nano docker-compose.yml

在 wordpress: 服务的 environment: 里加：

yaml
      MYSQL_PORT: 3307

⚠️ 注意缩进要跟 MYSQL_HOST: mariadb 对齐（YAML 对缩进敏感）。

# 第4步：改 entrypoint.sh（两处）
bash
nano requirements/wordpress/tools/entrypoint.sh

第一处 —— 健康检查加 -P 参数：

bash
until mysqladmin ping -h "${MYSQL_HOST}" -P "${MYSQL_PORT}" -u "${MYSQL_USER}" -p"${DB_PASSWORD}" --silent 2>/dev/null; do

第二处 —— dbhost 拼上端口：

bash
    --dbhost="${MYSQL_HOST}:${MYSQL_PORT}" \
# 第5步：清空卷（关键！不然 wp-config.php 不会重新生成）
bash
docker compose down
docker volume rm wp_data db_data

⚠️ 这一步会清空数据库和网站数据，相当于重新初始化整个网站。如果 wp-config.php 已经存在于卷里，entrypoint.sh 里 if [ ! -f wp-config.php ] 的判断会跳过 wp config create，改动就不会生效。

# 第6步：重建
bash
docker compose up --build -d
# 第7步：验证
bash
docker compose ps
docker compose logs wordpress --tail 30

浏览器打开：

https://jili.42.fr
常见坑位提醒
mysqladmin ping -h 不认 host:port 格式，必须拆成 -h 和 -P 两个参数分开传，否则健康检查会卡死在循环里。
卷持久化问题：如果之前测试生成过 wp-config.php，改代码不会自动生效，必须清空卷或手动 sed 改已存在的文件。
权限问题：数据库用户权限（host 匹配规则）可能在清空卷重新初始化后出问题，报 Access denied，可进入 mariadb 手动排查：
bash
  docker compose exec mariadb mysql -u root -p
事后还原（答辩测试完，恢复原状）

如果用 git 管理：

bash
git checkout .

如果没用 git，手动改回 3306 并重新清卷重建。