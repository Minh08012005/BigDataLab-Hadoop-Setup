param(
    [string]$Username = "student"
)

$ErrorActionPreference = 'Stop'
$runId = Get-Date -Format 'yyyyMMdd_HHmmss'
$destination = "/raw/citibike/sqoop/lan_$runId"

docker exec hadoop-node hdfs dfs -mkdir -p /raw/citibike/sqoop
if ($LASTEXITCODE -ne 0) { throw 'Could not create the HDFS parent directory.' }

Write-Host "HDFS destination: $destination"
Write-Host "PostgreSQL username: $Username"

docker exec -it hadoop-node sqoop import `
  --connect 'jdbc:postgresql://citibike-postgres:5432/citibike' `
  --username $Username -P `
  --table citibike_trips_lab `
  --target-dir $destination `
  --num-mappers 1 `
  --as-textfile `
  --fields-terminated-by '\t'

if ($LASTEXITCODE -ne 0) { throw 'Sqoop import failed. Check the error above.' }

docker exec hadoop-node hdfs dfs -ls -h $destination
if ($LASTEXITCODE -ne 0) { throw 'Could not list the HDFS output.' }

Write-Host 'Number of lines written to HDFS:'
docker exec hadoop-node bash -o pipefail -c "hdfs dfs -cat '$destination/part-m-*' | wc -l"
if ($LASTEXITCODE -ne 0) { throw 'Could not count the HDFS output lines.' }