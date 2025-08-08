{{/*
Redis library chart helpers
*/}}

{{/*
Create a default fully qualified app name for Redis.
*/}}
{{- define "redis-library.fullname" -}}
{{- if (index .Values "redis-library").redis.fullnameOverride }}
{{- (index .Values "redis-library").redis.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name (index .Values "redis-library").redis.nameOverride }}
{{- if contains $name .Release.Name }}
{{- printf "%s-redis" .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s-redis" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Redis labels
*/}}
{{- define "redis-library.labels" -}}
helm.sh/chart: {{ include "redis-library.chart" . }}
{{ include "redis-library.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/component: cache
{{- end }}

{{/*
Redis selector labels
*/}}
{{- define "redis-library.selectorLabels" -}}
app.kubernetes.io/name: {{ include "redis-library.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Redis chart name
*/}}
{{- define "redis-library.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Redis name
*/}}
{{- define "redis-library.name" -}}
{{- default .Chart.Name (index .Values "redis-library").redis.nameOverride | trunc 63 | trimSuffix "-" }}-redis
{{- end }}

{{/*
Redis deployment template
*/}}
{{- define "redis-library.deployment" -}}
{{- if (index .Values "redis-library").redis.enabled }}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "redis-library.fullname" . }}
  labels:
    {{- include "redis-library.labels" . | nindent 4 }}
spec:
  replicas: {{ (index .Values "redis-library").redis.replicaCount }}
  selector:
    matchLabels:
      {{- include "redis-library.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "redis-library.selectorLabels" . | nindent 8 }}
    spec:
      securityContext:
        {{- toYaml (index .Values "redis-library").redis.podSecurityContext | nindent 8 }}
      containers:
        - name: redis
          securityContext:
            {{- toYaml (index .Values "redis-library").redis.securityContext | nindent 12 }}
          image: "{{ (index .Values "redis-library").redis.image.repository }}:{{ (index .Values "redis-library").redis.image.tag }}"
          imagePullPolicy: {{ (index .Values "redis-library").redis.image.pullPolicy }}
          ports:
            - name: redis
              containerPort: 6379
              protocol: TCP
          livenessProbe:
            tcpSocket:
              port: redis
            initialDelaySeconds: 30
            periodSeconds: 10
            timeoutSeconds: 5
            failureThreshold: 3
          readinessProbe:
            exec:
              command:
                - redis-cli
                - ping
            initialDelaySeconds: 5
            periodSeconds: 10
            timeoutSeconds: 1
            failureThreshold: 3
          resources:
            {{- toYaml (index .Values "redis-library").redis.resources | nindent 12 }}
          volumeMounts:
            - name: redis-data
              mountPath: /data
      volumes:
        - name: redis-data
          {{- if (index .Values "redis-library").redis.persistence.enabled }}
          persistentVolumeClaim:
            claimName: {{ include "redis-library.fullname" . }}-data
          {{- else }}
          emptyDir: {}
          {{- end }}
{{- end }}
{{- end }}

{{/*
Redis service template
*/}}
{{- define "redis-library.service" -}}
{{- if (index .Values "redis-library").redis.enabled }}
apiVersion: v1
kind: Service
metadata:
  name: {{ include "redis-library.fullname" . }}
  labels:
    {{- include "redis-library.labels" . | nindent 4 }}
spec:
  type: ClusterIP
  ports:
    - port: 6379
      targetPort: redis
      protocol: TCP
      name: redis
  selector:
    {{- include "redis-library.selectorLabels" . | nindent 4 }}
{{- end }}
{{- end }}

{{/*
Redis PVC template
*/}}
{{- define "redis-library.pvc" -}}
{{- if and (index .Values "redis-library").redis.enabled (index .Values "redis-library").redis.persistence.enabled }}
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: {{ include "redis-library.fullname" . }}-data
  labels:
    {{- include "redis-library.labels" . | nindent 4 }}
spec:
  accessModes:
    - {{ (index .Values "redis-library").redis.persistence.accessMode }}
  resources:
    requests:
      storage: {{ (index .Values "redis-library").redis.persistence.size }}
  {{- if (index .Values "redis-library").redis.persistence.storageClass }}
  storageClassName: {{ (index .Values "redis-library").redis.persistence.storageClass }}
  {{- end }}
{{- end }}
{{- end }}

{{/*
Redis connection string
*/}}
{{- define "redis-library.connectionString" -}}
{{- if (index .Values "redis-library").redis.enabled -}}
redis://{{ include "redis-library.fullname" . }}:6379/0
{{- end -}}
{{- end }}
