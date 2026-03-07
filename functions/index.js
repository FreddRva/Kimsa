const { initializeApp } = require('firebase-admin/app');
const { getMessaging } = require('firebase-admin/messaging');
const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');

// Inicializar Firebase Admin
initializeApp();

/**
 * Función 1: Notificar a COCINA cuando se crea un nuevo pedido
 * Se activa cuando se crea un documento en la colección 'orders'
 */
exports.notifyKitchenOnNewOrder = onDocumentCreated('orders/{orderId}', async (event) => {
    const order = event.data?.data();
    if (!order) return;

    console.log(`Nuevo pedido creado: ${event.params.orderId}`);

    // Solo notificar si es un pedido nuevo (pending)
    if (order.status !== 'pending') return;

    const itemCount = order.items?.length ?? 0;
    const tableNumber = order.tableNumber ?? '?';
    const waiterName = order.waiterName ?? 'Mesero';
    const itemNames = order.items?.slice(0, 2).map(i => i.productName).join(', ') ?? '';
    const extraItems = itemCount > 2 ? ` +${itemCount - 2} más` : '';

    const message = {
        // Enviamos al topic de cocina (todos los que tienen rol kitchen/admin)
        topic: 'kitchen_orders',
        notification: {
            title: `🍽️ Nuevo Pedido — Mesa ${tableNumber}`,
            body: `${itemNames}${extraItems} (${itemCount} item${itemCount > 1 ? 's' : ''}) · ${waiterName}`,
        },
        data: {
            type: 'new_order',
            orderId: event.params.orderId,
            tableNumber: String(tableNumber),
            waiterName: String(waiterName),
            itemCount: String(itemCount),
        },
        android: {
            notification: {
                channelId: 'kitchen_channel',
                priority: 'high',
                sound: 'default',
            },
        },
        apns: {
            payload: {
                aps: {
                    sound: 'default',
                    badge: 1,
                },
            },
        },
    };

    try {
        const response = await getMessaging().send(message);
        console.log('Notificación a cocina enviada:', response);
    } catch (error) {
        console.error('Error enviando notificación a cocina:', error);
    }
});

/**
 * Función 2: Notificar al MOZO y CAJA cuando el pedido está listo
 * Se activa cuando cambia el estado de un pedido a 'ready'
 */
exports.notifyWaiterOnOrderReady = onDocumentUpdated('orders/{orderId}', async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();

    if (!before || !after) return;

    // Solo actuar si el status cambió a 'ready'
    if (before.status === after.status) return;
    if (after.status !== 'ready') return;

    const tableNumber = after.tableNumber ?? '?';
    const waiterName = after.waiterName ?? 'Mesero';
    const itemCount = after.items?.length ?? 0;

    console.log(`Pedido listo para mesa ${tableNumber}: ${event.params.orderId}`);

    const message = {
        // Enviamos al topic de mozos (waiter + cashier + admin)
        topic: 'ready_orders',
        notification: {
            title: `✅ Pedido Listo — Mesa ${tableNumber}`,
            body: `${itemCount} item${itemCount > 1 ? 's' : ''} listos para servir · Atendido por ${waiterName}`,
        },
        data: {
            type: 'order_ready',
            orderId: event.params.orderId,
            tableNumber: String(tableNumber),
            waiterName: String(waiterName),
        },
        android: {
            notification: {
                channelId: 'orders_channel',
                priority: 'high',
                sound: 'default',
            },
        },
        apns: {
            payload: {
                aps: {
                    sound: 'default',
                    badge: 1,
                },
            },
        },
    };

    try {
        const response = await getMessaging().send(message);
        console.log('Notificación a mozos/caja enviada:', response);
    } catch (error) {
        console.error('Error enviando notificación a mozos/caja:', error);
    }
});

/**
 * Función 3: Notificar a CAJA cuando el pedido fue entregado
 * Se activa cuando el status cambia a 'delivered'
 */
exports.notifyCashierOnOrderDelivered = onDocumentUpdated('orders/{orderId}', async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();

    if (!before || !after) return;
    if (before.status === after.status) return;
    if (after.status !== 'delivered') return;

    const tableNumber = after.tableNumber ?? '?';
    const total = Number(after.total ?? 0).toFixed(2);

    console.log(`Pedido entregado en mesa ${tableNumber}: ${event.params.orderId}`);

    const message = {
        topic: 'cashier_orders',
        notification: {
            title: `💰 Mesa ${tableNumber} — Lista para Cobrar`,
            body: `Total: S/ ${total} · El pedido fue entregado`,
        },
        data: {
            type: 'order_paid',
            orderId: event.params.orderId,
            tableNumber: String(tableNumber),
            total: String(total),
        },
        android: {
            notification: {
                channelId: 'cashier_channel',
                priority: 'default',
                sound: 'default',
            },
        },
    };

    try {
        const response = await getMessaging().send(message);
        console.log('Notificación a caja enviada:', response);
    } catch (error) {
        console.error('Error enviando notificación a caja:', error);
    }
});

/**
 * Función 4: Notificar a CAJA cuando el mozo solicita la cuenta
 * Se activa cuando el status cambia a 'waiting_payment' y existe requestedAccountAt
 */
exports.notifyCashierOnRequestAccount = onDocumentUpdated('orders/{orderId}', async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();

    if (!before || !after) return;
    if (before.status === after.status) return;
    if (after.status !== 'waiting_payment') return;

    const tableNumber = after.tableNumber ?? '?';
    const waiterName = after.waiterName ?? 'Mozo';
    const total = Number(after.total ?? 0).toFixed(2);

    console.log(`Cuenta solicitada para mesa ${tableNumber}: ${event.params.orderId}`);

    const message = {
        topic: 'cashier_orders',
        notification: {
            title: `💰 Mesa ${tableNumber} — Lista para Cobrar`,
            body: `Mozo ${waiterName} solicitó la cuenta. Total: S/ ${total}`,
        },
        data: {
            type: 'request_account',
            orderId: event.params.orderId,
            tableNumber: String(tableNumber),
            waiterName: String(waiterName),
            total: String(total),
        },
        android: {
            notification: {
                channelId: 'cashier_channel',
                priority: 'high',
                sound: 'default',
            },
        },
    };

    try {
        await getMessaging().send(message);
        console.log('Notificación de cuenta enviada a caja');
    } catch (error) {
        console.error('Error enviando notificación de cuenta:', error);
    }
});

/**
 * Función 5: Notificar a COCINA cuando un pedido es anulado
 * Se activa cuando el status cambia a 'cancelled'
 */
exports.notifyKitchenOnOrderCancelled = onDocumentUpdated('orders/{orderId}', async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();

    if (!before || !after) return;
    if (before.status === after.status) return;
    if (after.status !== 'cancelled') return;

    const tableNumber = after.tableNumber ?? '?';

    console.log(`Pedido ANULADO para mesa ${tableNumber}: ${event.params.orderId}`);

    const message = {
        topic: 'kitchen_orders',
        notification: {
            title: `❌ Pedido ANULADO — Mesa ${tableNumber}`,
            body: 'El pedido ha sido cancelado por el cajero/administrador.',
        },
        data: {
            type: 'order_cancelled',
            orderId: event.params.orderId,
            tableNumber: String(tableNumber),
        },
        android: {
            notification: {
                channelId: 'kitchen_channel',
                priority: 'high',
                sound: 'default',
            },
        },
    };

    try {
        await getMessaging().send(message);
        console.log('Notificación de anulación enviada a cocina');
    } catch (error) {
        console.error('Error enviando notificación de anulación:', error);
    }
});
