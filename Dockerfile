FROM maven:3-openjdk-17 as builder
WORKDIR /app
COPY pom.xml .
COPY src/ /app/src/
RUN mvn dependency:go-offline -Dmaven.artifact.threads=30
RUN mvn install -Dmaven.artifact.threads=30 -Dmaven.test.skip

# Use a smaller JRE image for the final stage
FROM eclipse-temurin:17-jre-alpine

# Install any necessary packages
RUN apk add --no-cache tzdata curl

# Create a non-root user for security
RUN addgroup -g 1001 -S polystox && \
    adduser -u 1001 -S polystox -G polystox

WORKDIR /app

# Copy only the JAR file from the builder stage
COPY --from=builder /app/target/polystox-0.0.1-SNAPSHOT.jar /app/app.jar

# Change ownership to the polystox user
RUN chown -R polystox:polystox /app

# Expose the correct port
EXPOSE 8081

# Add JVM options for container support
ENV JAVA_OPTS="-Xmx2g -XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+PrintGCDetails -XX:+PrintGCTimeStamps -Djava.security.egd=file:/dev/./urandom"

# Switch to non-root user
USER polystox

# Add a health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=60s --retries=3 \
  CMD curl -f http://localhost:8081/actuator/health || exit 1

# Run the application
ENTRYPOINT ["sh", "-c", "java $JAVA_OPTS -jar /app/app.jar"]
