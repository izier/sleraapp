import 'dart:async';
import 'dart:isolate';

class IsolateRunner {
  static Future<R> run<Q, R>(
    Future<R> Function(Q message) function,
    Q message,
  ) async {
    final response = ReceivePort();
    final errors = ReceivePort();
    final exits = ReceivePort();
    Isolate? isolate;
    StreamSubscription<dynamic>? responseSubscription;
    StreamSubscription<dynamic>? errorSubscription;
    StreamSubscription<dynamic>? exitSubscription;
    final completer = Completer<R>();

    void completeError(Object error, [StackTrace? stackTrace]) {
      if (!completer.isCompleted) {
        completer.completeError(error, stackTrace);
      }
    }

    responseSubscription = response.listen((message) {
      if (message is Map && message['ok'] == true) {
        if (!completer.isCompleted) {
          completer.complete(message['value'] as R);
        }
        return;
      }
      if (message is Map && message['ok'] == false) {
        completeError(
          RemoteError(
            message['error']?.toString() ?? 'Isolate failed',
            message['stackTrace']?.toString() ?? '',
          ),
        );
        return;
      }
      completeError(StateError('Isolate returned an unexpected response.'));
    });

    errorSubscription = errors.listen((message) {
      if (message is List && message.length >= 2) {
        completeError(RemoteError('${message[0]}', '${message[1]}'));
        return;
      }
      completeError(RemoteError('$message', ''));
    });

    exitSubscription = exits.listen((_) {
      completeError(StateError('Isolate exited before returning a result.'));
    });

    try {
      isolate = await Isolate.spawn<_IsolateMessage<Q>>(
        _isolateEntry,
        _IsolateMessage(function, message, response.sendPort),
        onError: errors.sendPort,
        onExit: exits.sendPort,
        errorsAreFatal: true,
      );
      return await completer.future;
    } finally {
      isolate?.kill(priority: Isolate.immediate);
      await responseSubscription.cancel();
      await errorSubscription.cancel();
      await exitSubscription.cancel();
      response.close();
      errors.close();
      exits.close();
    }
  }

  static void _isolateEntry<Q, R>(_IsolateMessage<Q> msg) async {
    try {
      final result = await msg.function(msg.message);
      msg.sendPort.send({'ok': true, 'value': result});
    } catch (e, st) {
      msg.sendPort.send({
        'ok': false,
        'error': e.toString(),
        'stackTrace': st.toString(),
      });
    }
  }
}

class _IsolateMessage<Q> {
  _IsolateMessage(this.function, this.message, this.sendPort);
  final Future<dynamic> Function(Q) function;
  final Q message;
  final SendPort sendPort;
}
