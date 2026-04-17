{{/* Shared helper templates for names, labels, images, and auth wiring. */}}
{{/*
Expand the name of the chart.
*/}}
{{- define "redis.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
Truncated at 63 chars because some Kubernetes name fields are limited.
*/}}
{{- define "redis.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart label value: <chart>-<version>
*/}}
{{- define "redis.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels applied to every resource.
*/}}
{{- define "redis.labels" -}}
helm.sh/chart: {{ include "redis.chart" . }}
{{ include "redis.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "redis.selectorLabels" -}}
app.kubernetes.io/name: {{ include "redis.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Master-specific selector labels
*/}}
{{- define "redis.master.selectorLabels" -}}
{{ include "redis.selectorLabels" . }}
app.kubernetes.io/component: master
{{- end }}

{{/*
Slave-specific selector labels
*/}}
{{- define "redis.slave.selectorLabels" -}}
{{ include "redis.selectorLabels" . }}
app.kubernetes.io/component: slave
{{- end }}

{{/*
ServiceAccount name
*/}}
{{- define "redis.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "redis.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Return the name of the Secret holding the Redis password.
If an existing secret is provided, use it; otherwise use the release-managed one.
*/}}
{{- define "redis.secretName" -}}
{{- if .Values.auth.existingSecret }}
{{- .Values.auth.existingSecret }}
{{- else }}
{{- printf "%s-auth" (include "redis.fullname" .) }}
{{- end }}
{{- end }}

{{/*
Return the key in the Secret that holds the Redis password.
*/}}
{{- define "redis.secretPasswordKey" -}}
{{- if .Values.auth.existingSecret -}}
{{- .Values.auth.existingSecretPasswordKey -}}
{{- else -}}
redis-password
{{- end -}}
{{- end }}

{{/*
Return the image reference for redis (repository:tag).
*/}}
{{- define "redis.image" -}}
{{- printf "%s:%s" .Values.image.repository .Values.image.tag }}
{{- end }}

{{/*
Return the image reference for the metrics exporter.
*/}}
{{- define "redis.metrics.image" -}}
{{- printf "%s:%s" .Values.metrics.image.repository .Values.metrics.image.tag }}
{{- end }}

{{/*
Build the "--requirepass" and "--masterauth" command-line flags for Redis.
These are appended to the redis-server invocation so the password is never
written to the ConfigMap (which is not a Secret).
*/}}
{{- define "redis.authFlags" -}}
{{- if .Values.auth.enabled -}}
--requirepass $(REDIS_PASSWORD) --masterauth $(REDIS_PASSWORD)
{{- end -}}
{{- end }}

{{/*
Render the env var block that injects the Redis password from the Secret.
Usage: {{ include "redis.authEnv" . | indent 12 }}
*/}}
{{- define "redis.authEnv" -}}
{{- if .Values.auth.enabled }}
- name: REDIS_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "redis.secretName" . }}
      key: {{ include "redis.secretPasswordKey" . }}
{{- end }}
{{- end }}

{{/*
Render the REDISCLI_AUTH env var used by liveness/readiness probes so the
redis-cli invocation inside the probe authenticates automatically.
*/}}
{{- define "redis.authCliEnv" -}}
{{- if .Values.auth.enabled }}
- name: REDISCLI_AUTH
  valueFrom:
    secretKeyRef:
      name: {{ include "redis.secretName" . }}
      key: {{ include "redis.secretPasswordKey" . }}
{{- end }}
{{- end }}
