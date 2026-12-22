# ImageFeed

Учебный проект курса iOS-разработки Яндекс Практикума.

[Техническое задание](https://github.com/yandex-praktikum/iOS-ImageFeed-Public)

Откройте `ImageFeed.xcodeproj` в Xcode и выберите симулятор iPhone с iOS 17 или новее.

В спринте 8 появились Launch Screen и локальная лента из 20 фотографий. В спринте 9 добавлены вкладка профиля и полноэкранный просмотр. Нажмите на фото в ленте, чтобы открыть его. Изображение можно перемещать, масштабировать и отправлять через системное меню «Поделиться».

В спринте 10 добавлен вход через OAuth 2.0. При первом запуске после заставки появляется кнопка «Войти». При следующем запуске с действующим токеном повторный вход не нужен.

В спринте 11 приложение загружает профиль Unsplash при запуске и после входа. Пока загружаются имя, логин и описание, на экране остаётся заставка. Аватар загружается отдельно через Kingfisher. При ошибке загрузки профиля запрос можно повторить. Если Unsplash отклонит токен с кодом 401, приложение предложит войти заново.

На время получения токена ProgressHUD показывает индикатор, а кнопка входа блокируется. Токен хранится в Keychain через SwiftKeychainWrapper. При обновлении со спринта 10 приложение переносит сохранённый токен из `UserDefaults` и удаляет прежнюю копию после успешной записи. Все три библиотеки подключены через Swift Package Manager.

В спринте 12 лента загружает фотографии из Unsplash Editorial по 10 за раз. На карточке видна дата публикации. Нажмите на фото, чтобы открыть полноразмерную версию, приблизить её, повернуть или поделиться. Если загрузка прервалась, запрос можно повторить. Для выхода нажмите кнопку справа от аватара и подтвердите действие.

Unsplash [перенёс прежние лайки в архив](https://unsplash.com/blog/introducing-bookmarks-download-all/). В ImageFeed сердечко добавляет фотографию в [приватную коллекцию](https://unsplash.com/documentation#add-a-photo-to-a-collection) или убирает её оттуда. Приложение создаёт коллекцию при первом лайке и узнаёт её по названию ImageFeed и описанию «Избранные фотографии из приложения ImageFeed». Если изменить эти поля вручную, приложение перестанет узнавать коллекцию. После выхода из аккаунта коллекция остаётся в Unsplash.

## Спринт 13. Тестирование

В `WebViewViewController` осталась работа с интерфейсом и событиями WebKit. `WebViewPresenter` управляет загрузкой, прогрессом и завершением входа. `AuthHelper` собирает запрос и проверяет адрес возврата, код и параметр `state`. Адреса API и OAuth собраны в `AuthConfiguration`.

Для запуска выберите схему `ImageFeed` и симулятор iPhone в Xcode, затем нажмите **⌘U**. Для этих тестов ключи Unsplash не нужны.

- `ImageFeedTests` проверяет авторизацию, отображение данных профиля, пагинацию, повтор запроса и пустую ленту.
- `ImageFeedUITests` запускает независимые сценарии `testAuth`, `testFeed` и `testProfile`. Первый проходит через форму в WKWebView и обмен кода на токен. Второй проверяет прокрутку, изменение лайка в обе стороны, открытие фото, изменение масштаба и возврат. Третий сверяет данные профиля и подтверждает выход.

В UI-тестах локальный сервер подменяет форму и ответы Unsplash. Приложение использует отдельные ключи хранения сессии. Подмена доступна только в Debug на симуляторе с заданным тестом портом. Для ручной проверки настоящего входа настройте ключи по инструкции ниже.

[Шесть краевых случаев в Charles Proxy и скриншоты](Docs/Charles/README.md)

## Настройка входа для локальной проверки

1. В [панели разработчика Unsplash](https://unsplash.com/oauth/applications) откройте своё приложение или зарегистрируйте новое. Проверьте, что Redirect URI совпадает со значением `urn:ietf:wg:oauth:2.0:oob` в `Constants.swift`. Приложение запрашивает `public`, `read_user`, `read_collections` и `write_collections`. После обновления со спринта 11 войдите заново, чтобы разрешить доступ к коллекциям.
2. Если файла `ImageFeed/UnsplashKeys.plist` ещё нет, скопируйте в него шаблон `UnsplashKeys.example.plist` из корня репозитория.
3. В локальном файле заполните поля `AccessKey` и `SecretKey` значениями из настроек приложения Unsplash. Пересоберите проект в Xcode.

Git игнорирует `UnsplashKeys.plist`. В учебной сборке файл попадает в ресурсы приложения, поэтому не распространяйте сборку с личными ключами. Без ключей при нажатии «Войти» появится подсказка по настройке.

[Схема авторизации Unsplash](https://unsplash.com/documentation/user-authentication-workflow#authorization-workflow) · [Правила использования API](https://help.unsplash.com/en/articles/2511245-unsplash-api-guidelines)

## Локальные фотографии из спринта 8

Фотографии загружены из бесплатного каталога по [лицензии Unsplash](https://unsplash.com/license).

1. [Mihail Macri](https://unsplash.com/photos/E51cY_fGXwA)
2. [Alex Kalinin](https://unsplash.com/photos/ABbhliMmmco)
3. [Elin Birgisdottir](https://unsplash.com/photos/AVQJ-W9MShI)
4. [Alvan Nee](https://unsplash.com/photos/Nms-W0u4J7c)
5. [Fabe collage](https://unsplash.com/photos/DbsWA5u4WNs)
6. [Joe Caione](https://unsplash.com/photos/qO-PIF84Vxg)
7. [James Barker](https://unsplash.com/photos/v3-zcCWMjgM)
8. [Kabo](https://unsplash.com/photos/rq4QAmRMLAk)
9. [Alvan Nee](https://unsplash.com/photos/T-0EW-SEbsE)
10. [Janesca](https://unsplash.com/photos/LouXZhzwF1s)
11. [Pauline Loroy](https://unsplash.com/photos/U3aF7hgUSrk)
12. [Erin Minuskin](https://unsplash.com/photos/uZFwrgLPNOs)
13. [fatty corgi](https://unsplash.com/photos/1QsQRkxnU6I)
14. [Jamie Street](https://unsplash.com/photos/sfq5WaN7lL4)
15. [Maurice DT](https://unsplash.com/photos/GfZ9Q1s58Ak)
16. [Berkay Gumustekin](https://unsplash.com/photos/ngqyo2AYYnE)
17. [Hynek Janáč](https://unsplash.com/photos/w7sHby4x4sg)
18. [Alvan Nee](https://unsplash.com/photos/G0lfUsch6nU)
19. [Anoir Chafik](https://unsplash.com/photos/2_3c4dIFYFU)
20. [Shavr IK](https://unsplash.com/photos/OzPc080tUXQ)
