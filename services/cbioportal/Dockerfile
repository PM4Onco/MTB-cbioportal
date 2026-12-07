# MTB-cbioportal-Image: offizielles v7.1.1 + PM4Onco-Core-Fork + PM4Onco-Frontend.
# Einfacher Aufruf (Kontext = dieses Verzeichnis, es werden keine lokalen Dateien benoetigt):
#   docker build -t test_build services/cbioportal
# Core und Frontend werden in eigenen Stages aus den oeffentlichen Repos gebaut.
# Das .git beider Repos bleibt in den Build-Stages und gelangt nicht ins Image.

ARG CORE_REPO=https://github.com/PM4Onco/cbioportal-core
ARG CORE_REF=v7.1.1-ukf
ARG CORE_BASE=d549d6ff4065e348eded87c5878ac5d1af570a6e
ARG FRONTEND_REPO=https://github.com/PM4Onco/cbioportal-frontend
ARG FRONTEND_COMMIT=7.1.1-ukf
ARG BRANCH_ENV=master

# ---- Core: Importer-Jar + Skripte -------------------------------------------
FROM maven:3-eclipse-temurin-21 AS core
ARG CORE_REPO
ARG CORE_REF
ARG CORE_BASE
RUN git clone -q "$CORE_REPO" /src \
 && git -C /src checkout -q --detach "$CORE_REF" \
 && git -C /src merge-base --is-ancestor "$CORE_BASE" HEAD \
    || { echo "Core-Ref $CORE_REF baut nicht auf $CORE_BASE auf" >&2; exit 1; }
WORKDIR /src
RUN touch src/main/resources/application.properties \
 && mvn -q clean package -DskipTests \
 && mkdir /out \
 && cp core-*.jar /out/core-IMPORTER.jar \
 && cp -R scripts /out/scripts \
 && cp requirements.txt /out/requirements.txt \
 && git rev-parse HEAD > /out/REVISION

# ---- Frontend: Bundle (benoetigt echtes git-Repo fuer git rev-parse) --------
FROM node:22.23.4 AS frontend
ARG FRONTEND_REPO
ARG FRONTEND_COMMIT
ARG BRANCH_ENV
RUN corepack enable
RUN git clone -q --no-checkout "$FRONTEND_REPO" /src \
 && cd /src \
 && if git show-ref --quiet "refs/remotes/origin/$FRONTEND_COMMIT"; then \
      git branch -f "$FRONTEND_COMMIT" "origin/$FRONTEND_COMMIT"; \
    fi \
 && git checkout -q --detach "$FRONTEND_COMMIT"
WORKDIR /src
ENV NODE_OPTIONS=--max-old-space-size=8192
RUN pnpm install --frozen-lockfile \
 && pnpm run buildModules \
 && BRANCH_ENV="$BRANCH_ENV" pnpm run build

# ---- Final -------------------------------------------------------------------
FROM cbioportal/cbioportal@sha256:47a3569824f5ffdf73f7102eda2404d0dc0e8fa71f8d9eb33972ef8ccc6319d4
ARG CORE_REPO
ARG CORE_REF
ARG CORE_BASE
ARG FRONTEND_COMMIT
ARG BRANCH_ENV
LABEL org.pm4onco.core.repo="${CORE_REPO}" \
      org.pm4onco.core.ref="${CORE_REF}" \
      org.pm4onco.core.base="${CORE_BASE}" \
      org.pm4onco.frontend.commit="${FRONTEND_COMMIT}" \
      org.pm4onco.frontend.branch-env="${BRANCH_ENV}"

RUN rm -rf /core/scripts /core/core-IMPORTER.jar /core/requirements.txt
COPY --from=core /out/scripts /core/scripts
COPY --from=core /out/core-IMPORTER.jar /core/core-IMPORTER.jar
COPY --from=core /out/requirements.txt /core/requirements.txt
COPY --from=core /out/REVISION /core/REVISION
RUN chmod -R a+x /core/scripts/

RUN rm -rf /cbioportal-webapp/reactapp
COPY --from=frontend /src/dist/reactapp /cbioportal-webapp/reactapp
