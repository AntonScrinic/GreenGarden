sealed class Result<T> {
  const Result();
}

class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

enum FailureKind { other, network, unauthorized, notFound, storage }

class Err<T> extends Result<T> {
  const Err(this.msg, {this.kind = FailureKind.other});
  final String msg;
  final FailureKind kind;
}
