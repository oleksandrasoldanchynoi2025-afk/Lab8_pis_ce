workspace "Chuhaister's Eyes" "Модель C4 системи аналізу умов місцевості та підтримки виживання" {

  !impliedRelationships false

  model {
    tourist = person "Турист / Мандрівник" "Отримує картину місцевості, оцінює безпеку дій та користується посібником в умовах автономного перебування"
    trustedPerson = person "Довірена особа" "Отримує сповіщення та координати туриста у разі підтвердження або відхилення ризикованої дії"

    geoService = softwareSystem "Сервіс довідкових геоданих" "Надає картографічні дані про рельєф, водойми та рослинність регіону" "External"
    hazardProviders = softwareSystem "Постачальники даних про ризики" "Зовнішні сервіси моніторингу погоди, пожежної небезпеки та надзвичайних ситуацій" "External"
    notificationGateway = softwareSystem "Служба екстрених сповіщень" "Надсилає SMS/месенджер-сповіщення довіреній особі" "External"

    chuhaister = softwareSystem "Chuhaister's Eyes" "Мобільна система аналізу ризиків місцевості, нечіткого оцінювання допустимості дій та офлайн-підтримки виживання" {
      mobileApp = container "Мобільний застосунок" "Інтерфейс вибору території та дії, відображення рекомендацій і перегляду посібника (UC-04, UC-05, UC-06)" "Android, Kotlin / Jetpack Compose" "Mobile"
      offlineDb = container "Локальне сховище (SQLite)" "Зберігає завантажені офлайн-пакети місцевості, кеш шарів ризику, довідник виживання та журнал подій" "SQLite" "Database"

      coreService = container "Серверний модуль аналізу (Core API)" "Агрегація шарів ризику, нечіткий вивід оцінки дій, керування пакетами та сповіщеннями" "Python, FastAPI" {
        group "Шар представлення" {
          apiController = component "Контролер оцінювання та картини" "Приймає запити від мобільного клієнта на формування картини та оцінку дій (UC-04, UC-05)" "FastAPI router"
        }
        group "Шар застосунку й домену" {
          mapManager = component "Керування картиною місцевості" "Координує паралельний збір даних, перевірку свіжості шарів та формування єдиної картини (UC-04)" "Python-модуль"
          evalManager = component "Керування оцінюванням" "Керує циклом оцінювання допустимості дії та фіксацією рішення користувача (UC-05)" "Python-модуль"
          fuzzyService = component "Сервіс оцінювання (Fuzzy Logic)" "Відбирає релевантні фактори ризику та виконує нечіткий вивід рекомендації (UC-05)" "Python, scikit-fuzzy"
          sourceService = component "Сервіс джерел та довідкових даних" "Визначає доступні онлайн-джерела ризиків та опитує геодані (UC-04)" "Python-модуль"
        }
        group "Шар інфраструктури (порти й адаптери)" {
          dataAdapters = component "Адаптери постачальників та офлайн-пакетів" "Реалізують патерн Adapter: нормалізують відповіді онлайн-джерел і розпаковують офлайн-пакети" "Python-модуль"
          repositories = component "Репозиторії даних (Layers & Logs)" "Реалізують ІРепозиторійШарів, ІРепозиторійОфлайнПакетів та ІРепозиторійЖурналу (патерн Repository)" "SQLAlchemy"
          notifyAdapter = component "Адаптер сповіщень" "Реалізує взаємодію зі службою сповіщень для інформування довіреної особи (UC-10)" "Python, httpx"
        }
      }

      centralDb = container "Центральна база даних" "Зберігає актуальні шари ризику, сформовані офлайн-пакети по регіонах, правила нечіткого виводу та журнал оцінок" "PostgreSQL + PostGIS" "Database"
    }

    tourist -> chuhaister "Запитує картину місцевості, оцінює безпеку дій, читає посібник"
    chuhaister -> geoService "Отримує довідкові дані про рельєф, водойми й рослинність"
    chuhaister -> hazardProviders "Опитує актуальні дані про загрози та погодні умови"
    chuhaister -> notificationGateway "Передає запит на сповіщення довіреної особи"
    notificationGateway -> trustedPerson "Доставляє сповіщення про рішення та координати туриста"

    tourist -> mobileApp "Обирає дію та переглядає рекомендації" "UI / Touch"
    mobileApp -> offlineDb "Читає офлайн-пакети, посібник та зберігає локальний журнал" "SQL"
    mobileApp -> coreService "Надсилає запит на картину місцевості та оцінку дії" "JSON/HTTPS"
    coreService -> geoService "Запитує рельєф, водойми та рослинність" "JSON/HTTPS"
    coreService -> hazardProviders "Отримує оперативні дані про ризики" "JSON/HTTPS"
    coreService -> centralDb "Читає та зберігає шари ризику, пакети й журнал" "SQL/TCP"
    coreService -> notificationGateway "Надсилає повідомлення для довіреної особи" "JSON/HTTPS"

    mobileApp -> apiController "Викликає REST API оцінювання та картини" "JSON/HTTPS"
    apiController -> evalManager "Передає запит на оцінку дії"
    evalManager -> mapManager "Запитує єдину картину місцевості (UC-04)"
    evalManager -> fuzzyService "Передає картину та дію для нечіткого виводу"
    evalManager -> repositories "Фіксує рішення користувача в журналі"
    evalManager -> notifyAdapter "Ініціює сповіщення довіреної особи (UC-10)"
    mapManager -> sourceService "Визначає джерела та отримує довідкові геодані"
    mapManager -> dataAdapters "Отримує та нормалізує шари ризику"
    mapManager -> repositories "Перевіряє свіжість і зберігає шари ризику"
    sourceService -> geoService "Запитує картографічні дані" "JSON/HTTPS"
    dataAdapters -> hazardProviders "Опитує зовнішні джерела ризиків" "JSON/HTTPS"
    dataAdapters -> repositories "Читає останній офлайн-пакет за відсутності мережі"
    repositories -> centralDb "Виконує транзакції читання/запису" "SQL/TCP"
    notifyAdapter -> notificationGateway "Відправляє сповіщення" "JSON/HTTPS"

    prod = deploymentEnvironment "Production" {
      deploymentNode "Мобільний пристрій туриста" "" "Android OS 12+" {
        mobileInst = containerInstance mobileApp
        offlineDbInst = containerInstance offlineDb
      }
      deploymentNode "Хмарний сервер застосунку" "" "Ubuntu Server 24.04 LTS, Docker Engine" {
        proxy = infrastructureNode "Зворотний проксі" "Термінація TLS та маршрутизація API-запитів" "Nginx"
        coreInst = containerInstance coreService
      }
      deploymentNode "Керований сервер баз даних" "" "PostgreSQL 16 + PostGIS" {
        centralDbInst = containerInstance centralDb
      }
    }
    mobileInst -> proxy "Надсилає API-запити (за наявності зв'язку)" "HTTPS, порт 443"
    proxy -> coreInst "Маршрутизує запити до FastAPI" "HTTP, порт 8000"
  }

  views {
    systemContext chuhaister "Context" "Діаграма системного контексту Chuhaister's Eyes" {
      include *
    }

    container chuhaister "Containers" "Діаграма контейнерів Chuhaister's Eyes" {
      include *
      exclude relationship==notificationGateway->trustedPerson
    }

    component coreService "Components" "Діаграма компонентів контейнера Core API" {
      include *
      exclude relationship==mobileApp->offlineDb
    }

    dynamic chuhaister "UC05" "Динамічна діаграма UC-05 «Оцінити допустимість дії»" {
      tourist -> mobileApp "1. Обирає дію та територію для оцінювання"
      mobileApp -> coreService "2. Надсилає запит на оцінювання допустимості дії"
      coreService -> geoService "3. Отримує довідкові дані про рельєф, водойми та рослинність (UC-04)"
      coreService -> hazardProviders "4. Опитує онлайн-джерела ризиків (UC-04)"
      coreService -> centralDb "5. Зберігає перевірені шари ризику та єдину картину (UC-04)"
      coreService -> mobileApp "6. Повертає оцінку дії та рекомендацію"
      mobileApp -> offlineDb "7. Зберігає результат локально та надає доступ до посібника (UC-06)"
      coreService -> notificationGateway "8. Надсилає сповіщення довіреній особі за згодою користувача (UC-10)"
    }

    deployment chuhaister prod "Deployment" "Діаграма розгортання, середовище Production" {
      include *
      exclude relationship==mobileInst->coreInst
    }

    styles {
      element "Element" {
        color #ffffff
      }
      element "Person" {
        shape Person
        background #08427b
      }
      element "Software System" {
        background #438dd5
      }
      element "External" {
        background #8b8b8b
      }
      element "Container" {
        background #438dd5
      }
      element "Mobile" {
        shape MobileDevicePortrait
      }
      element "Database" {
        shape Cylinder
      }
      element "Component" {
        background #b7d6f4
        color #000000
      }
      element "Infrastructure Node" {
        background #e5e5e5
        color #000000
      }
      relationship "Relationship" {
        style dashed
      }
    }
  }
}
