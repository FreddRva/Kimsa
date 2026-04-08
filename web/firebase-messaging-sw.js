// Firebase Messaging Service Worker
// Necesario para recibir notificaciones cuando la app Web está en background o cerrada

importScripts('https://www.gstatic.com/firebasejs/10.7.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.1/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyCjAdFNb-F1ghwfJT7rPEOSnmhsGqzgyr8',
  authDomain: 'kimsa-1b7bc.firebaseapp.com',
  projectId: 'kimsa-1b7bc',
  storageBucket: 'kimsa-1b7bc.firebasestorage.app',
  messagingSenderId: '443956561712',
  appId: '1:443956561712:web:cf7c90ff024f13ec26eaf5',
  measurementId: 'G-Q1S9VNNQV5'
});

const messaging = firebase.messaging();

// Manejar mensajes en background (app cerrada o en segundo plano)
messaging.onBackgroundMessage((payload) => {
  console.log('[firebase-messaging-sw.js] Background message:', payload);

  const type = payload.data?.type ?? '';

  const notificationTitle = payload.notification?.title ?? 'Kimsa Notificación';
  const notificationOptions = {
    body: payload.notification?.body ?? '',
    icon: '/icons/Icon-192.png',
    badge: '/icons/Icon-192.png',
    tag: type,
    data: payload.data,
    vibrate: [200, 100, 200],
    requireInteraction: type === 'new_order',
  };

  return self.registration.showNotification(notificationTitle, notificationOptions);
});

// Manejar click en la notificación → abrir o enfocar la ventana de la app
self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clientList) => {
      if (clientList.length > 0) {
        return clientList[0].focus();
      }
      return clients.openWindow('/');
    })
  );
});
