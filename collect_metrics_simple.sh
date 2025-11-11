#!/bin/bash

timestamp=$(date +%Y%m%d_%H%M%S)

echo "================================================"
echo "Azure App Service Metrics Collection"
echo "Started: $(date)"
echo "User: tiwo19"
echo "================================================"

# ============================================
# CONFIGURATION
# ============================================
start_time="2025-10-01T00:00:00Z"
end_time="2025-11-04T18:13:10Z"

# ============================================
# APP SERVICE PLANS (From your list)
# ============================================
plans=(
   "/subscriptions/<dummy-subscription-id>/resourcegroups/<dummy-rg>/providers/microsoft.web/serverfarms/asp-dummy1"
    "/subscriptions/<dummy-subscription-id>/resourcegroups/<dummy-rg>/providers/microsoft.web/serverfarms/asp-dummy2"

)

# ============================================
# APP SERVICES (From your list - excluding slots and static sites for now)
# ============================================
app_services=(
    "/subscriptions/<dummy-subscription-id>/resourcegroups/<dummy-rg>/providers/microsoft.web/sites/dummy-app1"
    "/subscriptions/<dummy-subscription-id>/resourcegroups/<dummy-rg>/providers/microsoft.web/sites/dummy-app2"

)

# ============================================
# COLLECT APP SERVICE PLAN METRICS
# ============================================
echo ""
echo "Step 1: Collecting App Service Plan Metrics..."
echo "--------------------------------------------"

plan_csv="app_service_plans_metrics_${timestamp}.csv"
echo "Timestamp,PlanName,ResourceGroup,Subscription,CpuPercentage_Avg,CpuPercentage_Max,MemoryPercentage_Avg,MemoryPercentage_Max,BytesReceived_Total,BytesSent_Total" > "$plan_csv"

total=${#plans[@]}
current=0

for plan in "${plans[@]}"; do
    ((current++))
    
    IFS='/' read -ra PARTS <<< "$plan"
    sub="${PARTS[2]}"
    rg="${PARTS[4]}"
    name="${PARTS[8]}"
    
    echo "[$current/$total] $name"
    
    # Collect metrics
    cpu_avg=$(az monitor metrics list --resource "$plan" --metric "CpuPercentage" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Average --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.average != null) | .average] | if length > 0 then (add / length) else 0 end')
    
    cpu_max=$(az monitor metrics list --resource "$plan" --metric "CpuPercentage" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Maximum --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.maximum != null) | .maximum] | if length > 0 then max else 0 end')
    
    mem_avg=$(az monitor metrics list --resource "$plan" --metric "MemoryPercentage" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Average --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.average != null) | .average] | if length > 0 then (add / length) else 0 end')
    
    mem_max=$(az monitor metrics list --resource "$plan" --metric "MemoryPercentage" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Maximum --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.maximum != null) | .maximum] | if length > 0 then max else 0 end')
    
    bytes_in=$(az monitor metrics list --resource "$plan" --metric "BytesReceived" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Total --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.total != null) | .total] | if length > 0 then add else 0 end')
    
    bytes_out=$(az monitor metrics list --resource "$plan" --metric "BytesSent" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Total --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.total != null) | .total] | if length > 0 then add else 0 end')
    
    echo "$(date -u +%Y-%m-%dT%H:%M:%SZ),$name,$rg,$sub,${cpu_avg:-0},${cpu_max:-0},${mem_avg:-0},${mem_max:-0},${bytes_in:-0},${bytes_out:-0}" >> "$plan_csv"
    
    echo "  ✓ CPU: ${cpu_avg:-0}% avg, ${cpu_max:-0}% max | Memory: ${mem_avg:-0}% avg"
done

echo ""
echo "✓ Saved to: $plan_csv"

# ============================================
# COLLECT APP SERVICE METRICS
# ============================================
echo ""
echo "Step 2: Collecting App Service Metrics..."
echo "--------------------------------------------"

app_csv="app_services_metrics_${timestamp}.csv"
echo "Timestamp,ResourceName,ResourceGroup,Subscription,CpuTime_Avg,MemoryWorkingSet_Avg,Requests_Total,AverageResponseTime_Avg,Http2xx_Total,Http4xx_Total,Http5xx_Total,BytesReceived_Total,BytesSent_Total" > "$app_csv"

total=${#app_services[@]}
current=0

for resource in "${app_services[@]}"; do
    ((current++))
    
    IFS='/' read -ra PARTS <<< "$resource"
    sub="${PARTS[2]}"
    rg="${PARTS[4]}"
    name="${PARTS[8]}"
    
    echo "[$current/$total] $name"
    
    # Collect metrics
    cpu=$(az monitor metrics list --resource "$resource" --metric "CpuTime" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Average --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.average != null) | .average] | if length > 0 then (add / length) else 0 end')
    
    mem=$(az monitor metrics list --resource "$resource" --metric "MemoryWorkingSet" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Average --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.average != null) | .average] | if length > 0 then (add / length) else 0 end')
    
    req=$(az monitor metrics list --resource "$resource" --metric "Requests" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Total --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.total != null) | .total] | if length > 0 then add else 0 end')
    
    resp=$(az monitor metrics list --resource "$resource" --metric "AverageResponseTime" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Average --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.average != null) | .average] | if length > 0 then (add / length) else 0 end')
    
    http2xx=$(az monitor metrics list --resource "$resource" --metric "Http2xx" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Total --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.total != null) | .total] | if length > 0 then add else 0 end')
    
    http4xx=$(az monitor metrics list --resource "$resource" --metric "Http4xx" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Total --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.total != null) | .total] | if length > 0 then add else 0 end')
    
    http5xx=$(az monitor metrics list --resource "$resource" --metric "Http5xx" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Total --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.total != null) | .total] | if length > 0 then add else 0 end')
    
    bytes_in=$(az monitor metrics list --resource "$resource" --metric "BytesReceived" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Total --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.total != null) | .total] | if length > 0 then add else 0 end')
    
    bytes_out=$(az monitor metrics list --resource "$resource" --metric "BytesSent" --start-time "$start_time" --end-time "$end_time" --interval PT1H --aggregation Total --output json 2>/dev/null | jq -r '[.value[0].timeseries[0].data[]? | select(.total != null) | .total] | if length > 0 then add else 0 end')
    
    echo "$(date -u +%Y-%m-%dT%H:%M:%SZ),$name,$rg,$sub,${cpu:-0},${mem:-0},${req:-0},${resp:-0},${http2xx:-0},${http4xx:-0},${http5xx:-0},${bytes_in:-0},${bytes_out:-0}" >> "$app_csv"
    
    echo "  ✓ Requests: ${req:-0} | Errors: ${http5xx:-0}"
done

echo ""
echo "✓ Saved to: $app_csv"

# ============================================
# DONE
# ============================================
echo ""
echo "================================================"
echo "COMPLETE! ✓"
echo "================================================"
echo "Files generated:"
echo "  1. $plan_csv (${#plans[@]} plans)"
echo "  2. $app_csv (${#app_services[@]} apps)"
echo ""
echo "Finished: $(date)"
echo "================================================"
