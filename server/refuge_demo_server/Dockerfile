FROM dart:3.13.5 AS build

WORKDIR /app
COPY pubspec.yaml ./
RUN dart pub get

# Copy only source and config directories so host `.dart_tool` paths never
# overwrite the container's `/root/.pub-cache` package_config.json.
COPY bin/ bin/
COPY lib/ lib/
COPY config/ config/
RUN dart build cli --target bin/main.dart --output build
RUN mv build/bundle/bin/main build/bundle/bin/server
RUN mkdir -p config lib/src/generated

FROM alpine:3.21
RUN apk add --no-cache wget ca-certificates
WORKDIR /app

ENV runmode=production
ENV serverid=default
ENV logging=normal
ENV role=monolith

COPY --from=build /runtime/ /
COPY --from=build /app/build/bundle/ ./
COPY --from=build /app/config/ config/

EXPOSE 8080 8081 8082

ENTRYPOINT ["./bin/server", "--mode=production", "--role=monolith"]
