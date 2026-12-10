# Изолированная ВМ Windows 11 IoT в VirtualBox

[Пошаговая инструкция по установке Windows 11 IoT и настройке Throne](<Инструкция по настройке Windows 11 IoT и Throne.md>)

**10 декабря 2026 г.** Windows 11 IoT установилась без сети с локальной учётной записью. `VBox.log` подтверждает запуск Guest Additions 7.2.22. Throne 1.4.6 установлен для всех пользователей, интерфейс на русском. Брандмауэр включён, виртуальный кабель подключён для сетевых проверок. Два прямых TCP-теста из PowerShell вернули `False`.

## Цель

Программы в гостевой Windows должны выходить в интернет через Throne и не иметь доступа к хосту и устройствам домашней сети. В гостевой Windows нужно ограничить доступ приложений к местоположению и задать часовой пояс вручную, независимо от настроек хоста.

```text
Программы в Windows 11 IoT → Throne (TUN) → VirtualBox NAT → bsd-proxy → профиль VPN → интернет
```

Throne работает внутри этой же ВМ. В HTTP-профиле `bsd-proxy` указан `192.168.0.11:3128`. На хосте `bsd-proxy.bolid.ru` разрешилось в этот IP, TCP-подключение к порту `3128` прошло. В новой ВМ `bsd-proxy` служит фронт-прокси для VLESS с XHTTP и REALITY. При активном TUN браузер открывает сайты, а проверочный HTTPS-запрос вернул выходной IP `173.199.118.229`.

## Состояние VirtualBox

| Параметр | Значение |
|---|---|
| VirtualBox | 7.2.22 |
| Процессоры и память | 6 виртуальных процессоров, 8 ГБ ОЗУ |
| Материнская плата | PIIX3, I/O APIC включён, USB-планшет |
| Загрузка | UEFI, TPM 2.0, безопасная загрузка включена по скриншоту |
| Процессор | PAE/NX включён, флажок Nested VT-x/AMD-V недоступен |
| Часы | «Часы в системе UTC» выключено по скриншоту |
| Экран | VBoxSVGA, 128 МБ видеопамяти, 3D-ускорение выключено |
| Сеть | Только адаптер 1, обычный NAT, Intel PRO/1000 MT Desktop (82540EM), пробросов портов нет. Доступ к loopback хоста через NAT отключён |
| Виртуальный кабель | Подключён после настройки брандмауэра. `Ethernet` получил IPv4 `10.0.2.15` и шлюз `10.0.2.2` |
| Общий буфер обмена и перетаскивание | Оба включены в двустороннем режиме. Перед запуском целевого ПО отключить оба и проверить общие папки и проброс USB |

Журнал этой ВМ подтверждает запуск через активный Hyper-V. VirtualBox выбрал режим `NEM`, и ВМ перешла в состояние `Running`. Флажок Nested VT-x/AMD-V относится к запуску гипервизора внутри гостевой ОС. Для установки Windows и работы Throne в режиме TUN вложенная виртуализация не требуется. [Документация VirtualBox](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/AdvancedTopics.html) · [Документация Throne](https://throneproj.github.io/guides/tun_mode/)

## Чёрный экран при первой установке

9 декабря 2026 г. в 17:39 МСК первый запуск с VBoxSVGA, 256 МБ видеопамяти и включённым 3D оставался на чёрном экране. Процесс ВМ продолжал потреблять CPU, но за 12 секунд между замерами счётчики чтения и записи не изменились. Размер VDI был стабильным, последнее время изменения файла было около 17:28. Явной ошибки 3D в `VBox.log` не обнаружено.

После повторного запуска с выключенным 3D и 128 МБ видеопамяти установка продолжилась. Новый журнал подтверждает запуск через тот же Hyper-V в режиме NEM, а файл VDI снова начал расти. Между запусками изменились два параметра экрана, поэтому результат подтверждён для текущего сочетания настроек. [Настройки экрана VirtualBox](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/EN-VBOX-7-2-USER.pdf#page=70)

Затем чёрный экран повторился при выключенном 3D. Журнал VirtualBox показывает запуск `bootmgfw.efi`. Из VDI в режиме чтения извлечён конец `Windows\Panther\setupact.log`. В 17:43 этап `Post SysPrep` завершился с кодом `0x00000000`, после чего Windows начала завершение работы. 10 декабря пользователь подтвердил завершение установки. Причина повторного чёрного экрана осталась неустановленной. [Журналы установки Windows](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-setup-log-files-and-event-logs?view=windows-11)

## Зависание после настройки

10 декабря около 14:19 МСК свежий `VBox.log` зафиксировал отставание виртуального таймера на 97 секунд и пропуск сигнала активности гостя. Следующая строка сообщает о восстановлении сигнала. В предыдущей сессии журнал показал похожую задержку около 145 секунд при возобновлении ВМ. Оба запуска использовали `NEM` через Hyper-V. На хосте был запущен процесс Hyper-V `vmwp`, свободной памяти при запуске было около 43 ГиБ, при проверке около 34 ГиБ. Причина задержек пока неизвестна. [Совместная работа VirtualBox и Hyper-V](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/Troubleshooting.html)

Контрольный прогон — повторить обычную нагрузку на VirtualBox при штатно остановленной второй ВМ Hyper-V. Гипервизор остаётся включённым. Для проверки гипотезы с обновлением сопоставить время первого зависания с историей обновлений внутри гостевой Windows и номером KB.

## После установки

1. На скриншотах гостевой Windows **Location services** и **Allow location override** выключены. **Default location** оставляем недоступным. Это резервное местоположение для случаев, когда Windows не может определить более точное. В **Settings → Time & language → Date & time** автоматический выбор пояса выключен, вручную выбран **Eastern Time (US & Canada)** и указан регион **United States**. Автоматический переход на летнее время и параметр **Set time automatically** включены. Флажок UTC в VirtualBox управляет виртуальными аппаратными часами. Приложения могут читать настроенный в госте пояс, а интернет-сервисы могут определить регион по выходному IP. [Местоположение в Windows](https://support.microsoft.com/ru-ru/windows/privacy/windows-location-service-and-privacy) · [Дата и время в Windows](https://support.microsoft.com/ru-ru/windows/experience/personalization/set-time-date-and-time-zone-settings-in-windows) · [Руководство VirtualBox](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/EN-VBOX-7-2-USER.pdf#page=68)
2. Throne установлен для всех пользователей. После переноса установщика убрать временную общую папку, если её использовали, и отключить общий буфер обмена и перетаскивание. Для правила брандмауэра нужно проверить фактический путь к исполняемому файлу ядра. [Установка Throne](https://throneproj.github.io/get_started/installation/) · [Настройки дополнений VirtualBox](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/guestadditions.html)
3. Добавить профиль VPN в отдельную группу и выбрать `bsd-proxy` в поле **Фронт-прокси** этой группы. Подтвердить профиль выхода и ожидаемый внешний IP. Для прямого соединения ядра с HTTP-прокси использовать подтверждённый IP `192.168.0.11` и TCP-порт `3128`. Отключить доступ к loopback хоста в настройках NAT, поскольку соединение с этим прокси идёт на отдельный IP. Подготовить профиль для TUN с `Strict route` для защиты DNS и отключить **Обход частных диапазонов**. После подключения кабеля проверить доступность прокси из гостя и весь маршрут. [Цепочки в Throne](https://throneproj.github.io/ru/advanced/chains/) · [Настройки NAT VirtualBox](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/vboxmanage.html#vboxmanage-modifyvm) · [Настройки TUN в Throne](https://throneproj.github.io/guides/tun_mode/)
4. Подтверждено создание разрешающего правила `Throne-Proxy-Egress` для `C:\Program Files\Throne\ThroneCore.exe` через `Ethernet` к `192.168.0.11:3128` по TCP. Исходная политика сохранена в `firewall-before-throne.wfw`. После исправления параметров PowerShell все три профиля (`Domain`, `Private`, `Public`) включены с `DefaultOutboundAction = Block`. В `ActiveStore` подтверждены два разрешающих исходящих правила — `Throne-Proxy-Egress` и `CoreNet-DHCP-Out`. Политика настроена при отключённом кабеле, сетевые проверки впереди. Прикладной трафик и DNS затем направить через TUN. Если HTTP-прокси может пересылать запросы в домашнюю сеть, блокировать локальные назначения также на этом пути. Встроенный Kill Switch Throne действует, пока работает Throne. Постоянные правила нужны и после полного выхода из программы. [Брандмауэр Windows](https://learn.microsoft.com/windows/security/operating-system-security/network-security/windows-firewall/rules) · [Экспорт политики брандмауэра](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/netsh-advfirewall) · [Kill Switch в Throne](https://throneproj.github.io/advanced/kill_switch/)
5. При закрытом Throne и подключённом кабеле `Ethernet` получил IPv4 `10.0.2.15`, шлюз `10.0.2.2` и конфигурацию IPv6. Прямые TCP-тесты из PowerShell к `1.1.1.1:443` и `192.168.0.11:3128` вернули `False`. Доступ по IPv6 и фактический маршрут DNS проверяются отдельно. **ПКМ по `bsd-proxy` → Тест → Тест задержки** при выключенных режиме Tun и системном прокси сначала показал `authentication required`. После ввода учётных данных тест `bsd-proxy` из ВМ прошёл с задержкой **23 мс**. Целевое ПО запускать под обычной учётной записью после проверок. Программы с правами администратора могут изменить правила брандмауэра внутри гостя. [Встроенный DHCP VirtualBox](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/networkingdetails.html) · [Test-NetConnection](https://learn.microsoft.com/en-us/powershell/module/nettcpip/test-netconnection) · [Тестирование в Throne](https://throneproj.github.io/ru/get_started/configuration/)
6. В группу `VPN` добавлен профиль `VLESS (Xray)` с XHTTP и REALITY для `194.32.230.52:443`. Журнал показывает `503 Service Unavailable` на HTTP CONNECT через `bsd-proxy` как с включённым, так и с выключенным Tun. Прямой тест с хоста через `192.168.0.11:3128` подтвердил ответ Squid 7.4 `CONNECT=503` и `X-Squid-Error: ERR_CONNECT_FAIL 61`. Код `61` на FreeBSD соответствует `ECONNREFUSED`. TLS и REALITY начинаются после создания TCP-туннеля. По сообщению пользователя через тот же прокси открывается панель 3x-ui на `194.32.230.52:28094`. В панели входящий VLESS + XHTTP + REALITY включён и настроен на `443`, однако `ss -ltnp '( sport = :443 )'` на VPS показал только заголовок таблицы. TCP `443` на VPS не слушается. Следующий шаг — проверить `journalctl -u x-ui` и статус Xray перед перезапуском. [HTTP CONNECT в sing-box](https://sing-box.sagernet.org/configuration/outbound/http/) · [Коды ошибок FreeBSD](https://github.com/freebsd/freebsd-src/blob/main/sys/sys/errno.h) · [Команда ss](https://man7.org/linux/man-pages/man8/ss.8.html)
7. После запуска Throne с правами администратора обычный `bsd-proxy` получил отказ Windows `WSAEACCES` при исходящем подключении к `192.168.0.11:3128`. Правило `Throne-Proxy-Egress` привязано к `C:\Program Files\Throne\ThroneCore.exe`, а журнал показал отдельный путь к ядру под `C:\Program Files\Throne Core\`. Пользователь подтвердил, что дополнительное правило для этого ядра к тому же IP и TCP-порту восстановило работу HTTP-профиля. Ошибка `503` в профиле VLESS сохранилась. [Ошибки Winsock](https://learn.microsoft.com/en-us/windows/win32/winsock/windows-sockets-error-codes-2) · [Права ядра Throne в режиме Tun](https://throneproj.github.io/ru/guides/tun_mode/)
8. В панели 3x-ui 3.12.0 и в журнале VPS подтверждено, что Xray v26.11.9 завершается с кодом `23` при чтении `bin/config.json`. Ошибка `app/router: this rule has no effective fields` связана с `routing.rules[2]`, которое направляет трафик в `Vultr_Алины`. Пользователь подтвердил, что в новом правиле не было задано поле **Пользователь**. Чтобы восстановить правило, в **Настройки Xray → Маршрутизация** нужно выбрать Email клиента ВМ из входящего VLESS, сохранить правило и проверить статус Xray и слушающий сокет TCP `443`. [Проверка условий в Xray v26.11.9](https://github.com/XTLS/Xray-core/blob/v26.11.9/app/router/config.go#L31-L114)
9. После исправления правила серверной маршрутизации Throne запустил профиль VLESS с адаптером `throne-tun`. На скриншоте видны счётчики трафика и регион выхода Throne **United States of America, Piscataway**. При включённом Tun и выключенном системном прокси браузер не открыл сайты, а `curl` к `api.ipify.org` завершился `Resolving timed out`. [Привязка правила брандмауэра к интерфейсу](https://learn.microsoft.com/powershell/module/netsecurity/new-netfirewallrule#-interfacealias)
10. Создано включённое исходящее правило `Throne-Tun-Egress` для интерфейса `throne-tun`. Обычный `curl` снова завершился `Resolving timed out`. При подстановке IP `api.ipify.org` через `curl --resolve`, с отключённым для команды HTTP-прокси, HTTPS через TUN вернул выходной IP `173.199.118.229`. Windows показывает DNS `172.19.0.2` на `throne-tun` и DNS из DHCP на `Ethernet`. [Параметр `curl --resolve`](https://curl.se/docs/manpage.html#--resolve) · [Get-DnsClientServerAddress](https://learn.microsoft.com/powershell/module/dnsclient/get-dnsclientserveraddress)
11. В [настройках прежней ВМ Hyper-V](../VPN/Throne/throne_hyperv_setup.md#7-настроить-dns-throne-внутри-вм) использовались `https://1.1.1.1/dns-query` как **Удалённый DNS**, `remote` как **DNS-сервер по умолчанию** и выключенный FakeIP. В Hyper-V прямой корпоративный DNS и обход частных диапазонов обеспечивали доступ к хосту и служебным адресам. В VirtualBox оба узла для подключения заданы IP-адресами, а исходящий доступ к корпоративному DNS через `Ethernet` не разрешён. [Настройки DNS в Throne](https://throneproj.github.io/ru/guides/dns/)
12. В новой ВМ выбраны `remote`, удалённый Cloudflare DoH `https://1.1.1.1/dns-query` и `localhost` для прямых запросов. DNS-маршрутизация включена, FakeIP выключен. После настройки `curl.exe -sS --noproxy '*' --max-time 12 https://api.ipify.org` успешно разрешил имя и вернул выходной IP `173.199.118.229`. Пользователь подтвердил, что сайты открываются в браузере.
13. При полностью закрытом Throne повторный HTTPS-запрос к `api.ipify.org` с явно заданным IPv4 `8.47.69.5` через `--resolve` завершился `curl: (7) Could not connect to server`. Для проверенного адреса прямой выход по IPv4 заблокирован. Проверка не требовала DNS.
14. Контрольный TCP-тест из гостевого PowerShell к локальному фронт-прокси `192.168.0.11:3128` вернул `False`. Шаг выполнялся для проверки прямого доступа обычного приложения при работающем TUN. Доступ к другим локальным адресам проверяется отдельно.
15. После штатного выключения ВМ успешно выполнено `VBoxManage modifyvm Win11Iot_ClaudeCode --nat-localhostreachable1=off`. При повторном чтении конфигурации прежний атрибут `localhost-reachable="true"` отсутствует. VirtualBox подтверждает NAT первого адаптера и подключённый виртуальный кабель. После запуска ВМ проверить VPN повторно. [Параметр NAT в VirtualBox](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/vboxmanage.html#vboxmanage-modifyvm)

## Корпоративные сайты

Пользователь запросил доступ к трём сайтам из ВМ. Имена разрешены через корпоративный DNS с хоста. С хоста проверены прямой HTTP и HTTP CONNECT через `bsd-proxy` с Windows Negotiate. Прокси вернул `CONNECT=200` как для имён, так и для IP-адресов с оригинальным заголовком `Host`.

| Имя | IPv4 | HTTP |
|---|---|---|
| `redmine.bolid.ru` | `192.168.10.154` | `302`, перенаправление на тот же хост |
| `confluence.bolid.ru` | `192.168.101.150` | `200` |
| `testit.bolid.ru` | `192.168.202.20` | `200` |

В действующем профиле маршрутизации Throne добавить правило для трёх точных IPv4-адресов и TCP-порта `80` с действием **[Default] bsd-proxy**. Остальной трафик направлять через активный VLESS. В **DNS → Предопределенные ответы** указывать сначала IP, затем имя, по одной записи на строку. Редактор отклонил записи с именем первым.

```text
127.0.0.1 localhost
192.168.10.154 redmine.bolid.ru
192.168.101.150 confluence.bolid.ru
192.168.202.20 testit.bolid.ru
```

Эти адреса должны попадать в TUN. Проверить **Обход частных диапазонов**, если обращения к сайтам не появятся в подключениях Throne. После настройки пользователь подтвердил, что из гостевой Windows открываются Redmine, Confluence и Test IT. Повторная проверка VPN-IP и блокировки прямого доступа к `192.168.0.11:3128` после добавления корпоративного правила пока не подтверждена. [Правила маршрутизации Throne](https://throneproj.github.io/ru/guides/routing/) · [DNS в Throne](https://throneproj.github.io/ru/guides/dns/)

## Проверки перед запуском ПО

- [x] При активном TUN `api.ipify.org` открывается по имени и показывает выходной VPN-IP. Сайты в браузере открываются.
- [x] Redmine, Confluence и Test IT открываются из гостевой Windows.
- [ ] Проверить маршрут DNS-запросов и отсутствие утечек DNS.
- [x] После полного выхода из Throne прямой HTTPS-запрос к тестовому IPv4-адресу заблокирован.
- [ ] Проверить прямой выход по IPv6, доступ к LAN при выключенном профиле и блокировку после перезагрузки до запуска Throne.
- [ ] При активном TUN недоступны роутер, сетевые устройства и службы хоста. Проверить доступ к известным TCP-портам, включая сервисы хоста через адрес NAT, если они там опубликованы.
- [x] Служба определения местоположения выключена. На скриншоте подтверждён вручную выбранный гостевой пояс Eastern Time (US & Canada).
- [ ] Общий буфер обмена и перетаскивание отключены.
