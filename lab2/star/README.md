# Лаба 2 ★ — устойчивый стек

Запуск из корня репозитория в PowerShell:

```powershell
docker compose -p lab2star -f lab2/star/compose.yml up -d --build --wait
```

Сайт: http://localhost:8084. Добавить заметку, затем выполнить `powershell -ExecutionPolicy Bypass -File lab2/star/recover.ps1`. Проверяется именно `/api/notes`, который обращается к БД. Политика restart применяется при аварийном завершении процесса, а не при ручном docker stop. Перед экспериментом дать контейнеру поработать хотя бы 10 секунд.

## CPU

```powershell
$env:STAR_CPU='0.05'
docker compose -p lab2star -f lab2/star/compose.yml up -d --no-deps --force-recreate --wait backend
```

В одном PowerShell запустить `powershell -ExecutionPolicy Bypass -File lab2/star/load.ps1 -Seconds 30 -Workers 8`, в другом `docker stats --no-stream` несколько раз во время нагрузки. Счётчики троттлинга: `docker exec lab2star-backend-1 cat /sys/fs/cgroup/cpu.stat` до и после нагрузки (cgroup v2). Затем вернуть STAR_CPU=0.5 и повторить с теми же параметрами. Сравнить прирост nr_throttled, throttled_usec и количество успешных запросов.

## OOM

Контролируемый эксперимент в отдельном одноразовом контейнере с тем же образом backend (не в БД):

```powershell
$image = docker inspect --format '{{.Image}}' lab2star-backend-1
docker run --name lab2star-oom --memory 48m --memory-swap 48m --entrypoint python $image -c 'x=bytearray(96*1024*1024); print(len(x))'
docker inspect --format 'OOMKilled={{.State.OOMKilled}} ExitCode={{.State.ExitCode}}' lab2star-oom
docker rm lab2star-oom
docker run --rm --memory 192m --memory-swap 192m --entrypoint python $image -c 'x=bytearray(96*1024*1024); print(len(x))'
```

Для финальной проверки выставить STAR_CPU=0.5, STAR_MEM=192m, пересоздать backend и повторить HTTP-нагрузку. Не выдавать отдельный синтетический OOM за падение HTTP-сервиса под нагрузкой: это демонстрация механизма ограничения памяти на том же образе. При необходимости отдельно исследовать OOM самого backend под нагрузкой.
