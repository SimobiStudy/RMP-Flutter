
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class HttpPage extends StatefulWidget {
  const HttpPage({super.key});

  @override
  State<HttpPage> createState() => _HttpPageState();
}

Future<Uint8List> getImageExample() async {
  final response = await http.get(
    Uri.parse('https://httpbin.org/image/png'),
  );
  if (response.statusCode == 200) { 
    return response.bodyBytes;
  }
  throw Exception('Ошибка загрузки: ${response.statusCode}');
}

class _HttpPageState extends State<HttpPage> {



  late final _imageFuture;
  @override
  void initState() {
    super.initState();
    _imageFuture = getImageExample();
    
  }



  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(future: _imageFuture, builder: (context, snapshot)
    {
      if (snapshot.connectionState == ConnectionState.waiting)
      {
        return const CircularProgressIndicator();
      }
      if (snapshot.hasData)
      {
        return Image.memory(snapshot.data!);
      }
      return const Column();
    });
    
  }
}