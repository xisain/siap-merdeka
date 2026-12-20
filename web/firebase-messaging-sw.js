importScripts('https://www.gstatic.com/firebasejs/10.14.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.14.1/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyBrRWLnVXTdA06XCEJJSOfDJ4aZlRIX734',
  authDomain: 'absensi-pkm-merdeka.firebaseapp.com',
  projectId: 'absensi-pkm-merdeka',
  storageBucket: 'absensi-pkm-merdeka.firebasestorage.app',
  messagingSenderId: '165953762825',
  appId: '1:165953762825:web:5d0f3be6f8967514faaad8',
  measurementId: 'G-1VMQESFEGR',
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage(function (payload) {
  const notification = payload.notification || {};
  const data = payload.data || {};

  // Avoid duplicate notification if FCM already auto-displays the `notification` payload,
  // unless title/body only exist inside `data`.
  if (payload.notification) {
    return;
  }

  const title = notification.title || data.title || 'Pengingat Presensi';
  const body =
    notification.body ||
    data.body ||
    'Ketuk untuk mengisi presensi sekarang.';

  self.registration.showNotification(title, {
    body: body,
    icon: '/icons/icon-192.png',
    badge: '/icons/icon-192.png',
    data: data,
  });
});

self.addEventListener('notificationclick', function (event) {
  event.notification.close();
  const data = (event.notification && event.notification.data) || {};
  const route = data.route || '/presensi';
  const targetUrl = new URL(route, self.location.origin).href;

  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then(function (clientList) {
      for (let i = 0; i < clientList.length; i++) {
        const client = clientList[i];
        if (client.url.startsWith(self.location.origin) && 'focus' in client) {
          client.navigate(targetUrl);
          return client.focus();
        }
      }
      if (clients.openWindow) {
        return clients.openWindow(targetUrl);
      }
    })
  );
});
