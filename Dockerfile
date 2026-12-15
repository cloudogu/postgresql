ARG PG_MAJOR=19
ARG PG_MINOR=0

ARG ALPINE_VERSION=3.24

FROM registry.cloudogu.com/official/base:3.24.4-1 AS base-image

FROM postgres:${PG_MAJOR}.${PG_MINOR}-alpine${ALPINE_VERSION}

LABEL NAME="official/postgresql" \
      VERSION="19.0-0" \
      maintainer="hello@cloudogu.com"

# change the UID and GID for the postgres-user to 1000 so it matches the volume-mounts
RUN set -eux; \
    apk add --no-cache shadow; \
    groupmod -g 1000 postgres; \
    usermod -u 1000 -g 1000 postgres; \
    chown -R 1000:1000 /var/lib/postgresql /var/run/postgresql; \
    apk del shadow

# Upgrade all the alpine packages, because postgres base-image brings some cve's piggyback
RUN apk upgrade --no-cache

RUN apk add --no-cache gosu \
    && rm /usr/local/bin/gosu \
    && gosu --version \
    && gosu nobody true

# === Copy doguctl ===
COPY --from=base-image /usr/local/bin/doguctl /usr/local/bin/

# Copy migrations scripts
COPY resources/migrations/ /docker-entrypoint-initdb.d/
RUN chmod +x /docker-entrypoint-initdb.d/*.sh

COPY resources/ /
RUN rm -rf /migrations

HEALTHCHECK --interval=5s CMD doguctl healthy postgresql || exit 1

EXPOSE 5432

ENTRYPOINT ["/startup.sh"]

CMD ["postgres"]
