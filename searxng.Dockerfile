ARG SEARXNG_BASE_IMAGE=${SEARXNG_BASE_IMAGE:?}

FROM ${SEARXNG_BASE_IMAGE} as searxng

USER root

RUN sed -i 's/:977:/:1000:/g' /etc/passwd /etc/group \
    && chown -R 1000:1000 /etc/searxng /var/cache/searxng /usr/local/searxng

 USER 1000:1000