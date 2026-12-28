{{- define "kcp.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "kcp.chartName" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "kcp.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "kcp.version" -}}
{{- if .Values.kcp.tag -}}
{{- .Values.kcp.tag -}}
{{- else -}}
v{{- .Chart.AppVersion -}}
{{- end -}}
{{- end -}}

{{- define "kcp.batteries" -}}
{{- $batteries := .Values.kcp.batteries -}}
{{- if .Values.kcp.monitoring.serviceMonitor.enabled -}}
{{- $batteries = append $batteries "metrics-viewer" -}}
{{- end -}}
{{- $batteries | uniq | join "," -}}
{{- end -}}

{{- define "kcp.imagePullSecrets" -}}
{{- range .Values.global.imagePullSecrets }}
{{- if eq (typeOf .) "map[string]interface {}" }}
- {{ toYaml . | trim }}
{{- else }}
- name: {{ . }}
{{- end }}
{{- end }}
{{- end -}}

{{- define "frontproxy.fullname" -}}
{{- $trimmedName := printf "%s" (include "kcp.fullname" .) | trunc 52 | trimSuffix "-" -}}
{{- printf "%s-front-proxy" $trimmedName | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "frontproxy.version" -}}
{{- if .Values.kcpFrontProxy.tag -}}
{{- .Values.kcpFrontProxy.tag -}}
{{- else -}}
v{{- .Chart.AppVersion -}}
{{- end -}}
{{- end -}}

{{- /*
Fails the render unless the compatibility version is a full semantic version.
key: values key named in the error message
value: configured compatibility version
*/ -}}
{{- define "kcp.validateCompatibilityVersion" -}}
{{- if not (regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+(-[0-9A-Za-z.-]+)?(\\+[0-9A-Za-z.-]+)?$" (trimPrefix "v" (toString .value))) -}}
{{- fail (printf "%s must be a semantic version, e.g. 0.33.1, got %q" .key (toString .value)) -}}
{{- end -}}
{{- end -}}

{{- /*
kcp version used for version checks.
Defaults to the image tag. The compatibility version always takes precedence if set.
*/ -}}
{{- define "kcp.compatibilityVersion" -}}
{{- if .Values.kcp.compatibilityVersion -}}
{{- include "kcp.validateCompatibilityVersion" (dict "key" "kcp.compatibilityVersion" "value" .Values.kcp.compatibilityVersion) -}}
{{- .Values.kcp.compatibilityVersion -}}
{{- else -}}
{{- include "kcp.version" . -}}
{{- end -}}
{{- end -}}

{{- /*
kcp-front-proxy version used for version checks.
Defaults to the image tag. The compatibility version always takes precedence if set.
*/ -}}
{{- define "frontproxy.compatibilityVersion" -}}
{{- if .Values.kcpFrontProxy.compatibilityVersion -}}
{{- include "kcp.validateCompatibilityVersion" (dict "key" "kcpFrontProxy.compatibilityVersion" "value" .Values.kcpFrontProxy.compatibilityVersion) -}}
{{- .Values.kcpFrontProxy.compatibilityVersion -}}
{{- else -}}
{{- include "frontproxy.version" . -}}
{{- end -}}
{{- end -}}

{{- define "kcp.mountsProxyCompatible" -}}
{{- $version := trimPrefix "v" . -}}
{{- if regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+" $version -}}
{{- if semverCompare ">=0.31.6 <0.32.0 || >=0.32.3" $version -}}
true
{{- end -}}
{{- else -}}
true
{{- end -}}
{{- end -}}

{{- /*
kcp 0.34+ front-proxy discovers shards through --shard-peer-kubeconfig and
ignores --root-kubeconfig. Older releases require --root-kubeconfig and do not
know --shard-peer-kubeconfig. Non-semver tags (e.g. "latest", "main") are
treated as current unless a compatibility version is set.
*/ -}}
{{- define "kcp.shardPeersCompatible" -}}
{{- $version := trimPrefix "v" . -}}
{{- if regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+" $version -}}
{{- if semverCompare ">=0.34.0-0" $version -}}
true
{{- end -}}
{{- else -}}
true
{{- end -}}
{{- end -}}

{{- define "etcd.fullname" -}}
{{- $trimmedName := printf "%s" (include "kcp.fullname" .) | trunc 58 | trimSuffix "-" -}}
{{- printf "%s-etcd" $trimmedName | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "common.labels" -}}
app.kubernetes.io/name: {{ template "kcp.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ include "kcp.chartName" . }}
{{- end -}}

{{- define "common.labels.selector" -}}
app.kubernetes.io/name: {{ template "kcp.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}
