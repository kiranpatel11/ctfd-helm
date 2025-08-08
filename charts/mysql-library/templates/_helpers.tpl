{{/*
MySQL library chart helpers
*/}}

{{/*
Create a default fully qualified app name for MySQL.
*/}}
{{- define "mysql-library.fullname" -}}
{{- if (index .Values "mysql-library").mysql.fullnameOverride }}
{{- (index .Values "mysql-library").mysql.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name (index .Values "mysql-library").mysql.nameOverride }}
{{- if contains $name .Release.Name }}
{{- printf "%s-mysql" .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s-mysql" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
MySQL labels
*/}}
{{- define "mysql-library.labels" -}}
helm.sh/chart: {{ include "mysql-library.chart" . }}
{{ include "mysql-library.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/component: database
{{- end }}

{{/*
MySQL selector labels
*/}}
{{- define "mysql-library.selectorLabels" -}}
app.kubernetes.io/name: {{ include "mysql-library.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
MySQL chart name
*/}}
{{- define "mysql-library.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
MySQL name
*/}}
{{- define "mysql-library.name" -}}
{{- default .Chart.Name (index .Values "mysql-library").mysql.nameOverride | trunc 63 | trimSuffix "-" }}-mysql
{{- end }}

{{/*
MySQL deployment template
*/}}
{{- define "mysql-library.deployment" -}}
{{- if (index .Values "mysql-library").mysql.enabled }}
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "mysql-library.fullname" . }}
  labels:
    {{- include "mysql-library.labels" . | nindent 4 }}
spec:
  replicas: {{ (index .Values "mysql-library").mysql.replicaCount }}
  selector:
    matchLabels:
      {{- include "mysql-library.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "mysql-library.selectorLabels" . | nindent 8 }}
    spec:
      securityContext:
        {{- toYaml (index .Values "mysql-library").mysql.podSecurityContext | nindent 8 }}
      containers:
        - name: mysql
          securityContext:
            {{- toYaml (index .Values "mysql-library").mysql.securityContext | nindent 12 }}
          image: "{{ (index .Values "mysql-library").mysql.image.repository }}:{{ (index .Values "mysql-library").mysql.image.tag }}"
          imagePullPolicy: {{ (index .Values "mysql-library").mysql.image.pullPolicy }}
          ports:
            - name: mysql
              containerPort: 3306
              protocol: TCP
          env:
            - name: MYSQL_ROOT_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: {{ include "mysql-library.fullname" . }}-secret
                  key: mysql-root-password
            - name: MYSQL_DATABASE
              value: {{ (index .Values "mysql-library").mysql.database | quote }}
            - name: MYSQL_USER
              value: {{ (index .Values "mysql-library").mysql.username | quote }}
            - name: MYSQL_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: {{ include "mysql-library.fullname" . }}-secret
                  key: mysql-password
          livenessProbe:
            exec:
              command:
                - sh
                - -c
                - "mysqladmin ping -u root -p$MYSQL_ROOT_PASSWORD"
            initialDelaySeconds: 60
            periodSeconds: 30
            timeoutSeconds: 10
            failureThreshold: 3
          readinessProbe:
            exec:
              command:
                - sh
                - -c
                - "mysql -u $MYSQL_USER -p$MYSQL_PASSWORD -e 'SELECT 1'"
            initialDelaySeconds: 30
            periodSeconds: 10
            timeoutSeconds: 5
            failureThreshold: 3
          resources:
            {{- toYaml (index .Values "mysql-library").mysql.resources | nindent 12 }}
          volumeMounts:
            - name: mysql-data
              mountPath: /var/lib/mysql
      volumes:
        - name: mysql-data
          {{- if (index .Values "mysql-library").mysql.persistence.enabled }}
          persistentVolumeClaim:
            claimName: {{ include "mysql-library.fullname" . }}-data
          {{- else }}
          emptyDir: {}
          {{- end }}
{{- end }}
{{- end }}

{{/*
MySQL service template
*/}}
{{- define "mysql-library.service" -}}
{{- if (index .Values "mysql-library").mysql.enabled }}
apiVersion: v1
kind: Service
metadata:
  name: {{ include "mysql-library.fullname" . }}
  labels:
    {{- include "mysql-library.labels" . | nindent 4 }}
spec:
  type: ClusterIP
  ports:
    - port: 3306
      targetPort: mysql
      protocol: TCP
      name: mysql
  selector:
    {{- include "mysql-library.selectorLabels" . | nindent 4 }}
{{- end }}
{{- end }}

{{/*
MySQL PVC template
*/}}
{{- define "mysql-library.pvc" -}}
{{- if and (index .Values "mysql-library").mysql.enabled (index .Values "mysql-library").mysql.persistence.enabled }}
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: {{ include "mysql-library.fullname" . }}-data
  labels:
    {{- include "mysql-library.labels" . | nindent 4 }}
spec:
  accessModes:
    - {{ (index .Values "mysql-library").mysql.persistence.accessMode }}
  resources:
    requests:
      storage: {{ (index .Values "mysql-library").mysql.persistence.size }}
  {{- if (index .Values "mysql-library").mysql.persistence.storageClass }}
  storageClassName: {{ (index .Values "mysql-library").mysql.persistence.storageClass }}
  {{- end }}
{{- end }}
{{- end }}

{{/*
MySQL secret template
*/}}
{{- define "mysql-library.secret" -}}
{{- if (index .Values "mysql-library").mysql.enabled }}
apiVersion: v1
kind: Secret
metadata:
  name: {{ include "mysql-library.fullname" . }}-secret
  labels:
    {{- include "mysql-library.labels" . | nindent 4 }}
type: Opaque
data:
  mysql-root-password: {{ (index .Values "mysql-library").mysql.rootPassword | b64enc }}
  mysql-password: {{ (index .Values "mysql-library").mysql.password | b64enc }}
{{- end }}
{{- end }}

{{/*
MySQL connection string
*/}}
{{- define "mysql-library.connectionString" -}}
{{- if (index .Values "mysql-library").mysql.enabled -}}
mysql+pymysql://{{ (index .Values "mysql-library").mysql.username }}:{{ (index .Values "mysql-library").mysql.password }}@{{ include "mysql-library.fullname" . }}:3306/{{ (index .Values "mysql-library").mysql.database }}
{{- end -}}
{{- end }}
