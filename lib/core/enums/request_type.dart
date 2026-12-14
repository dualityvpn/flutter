enum RequestType {
  get,
  post,
  delete,
  patch;

  static RequestType fromString(String method) {
    if (method == 'POST') {
      return RequestType.post;
    } else if (method == 'DELETE') {
      return RequestType.delete;
    } else if (method == 'PATCH') {
      return RequestType.patch;
    }
    return RequestType.get;
  }
}
