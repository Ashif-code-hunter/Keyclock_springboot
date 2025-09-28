FROM gradle:8.3-jdk17 AS build
WORKDIR /app
COPY . .
RUN ./gradlew build -x test

FROM eclipse-temurin:17-jre-alpine
WORKDIR /app
COPY --from=build /app/build/libs/*.jar app.jar

# Create directory for logs
RUN mkdir -p /app/logs


EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
