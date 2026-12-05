import 'dart:async';
import 'dart:convert';


import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/AdditionalComponents/AddMenu.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabasePage extends StatefulWidget {
  const SupabasePage({super.key});

  @override
  State<SupabasePage> createState() => _SupabasePageState();
}

class _SupabasePageState extends State<SupabasePage> {
  final _usersController =
      StreamController<List<Map<String, dynamic>>>.broadcast();

  final _scrollbarController = ScrollController();

  StreamSubscription<List<Map<String, dynamic>>>? _realtimeSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _usersControllerSubscription;
  List<Map<String, dynamic>> _users = [];
  String? _serverError;
  bool _isRealtimeEnabled = false;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _canDelete = false;

  int? selectedItemIndex = 0;

  SupabaseClient get _supabase => Supabase.instance.client;

  void initAsync() async {
    var tempCanDel = await canDeleteCheck();
    setState(() {
      _canDelete = tempCanDel;
    });
    
  }

  @override
  void initState() {
    super.initState();
    _usersControllerSubscription = _usersController.stream.listen((users) {
      if (!mounted) return;
      setState(() {
        _users = users;
        _isLoading = false;
        _serverError = null;
      });
    });

    final session = _supabase.auth.currentSession;
    if (session == null || session.isExpired) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/supabase/auth');
        }
      });
      return;
    }

    
    initAsync();
    //fetchData();
  }

  Future<void> fetchData() async {
    if (_isLoading || _isRealtimeEnabled) return;

    setState(() {
      _isLoading = true;
      _serverError = null;
    });
    try {
      final result = await _supabase.from('Users').select();
      if (!mounted) return;
      _usersController.add(
        result.map((row) => Map<String, dynamic>.from(row)).toList(),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _serverError = error.toString();
      });
    }
  }

  void subscribe() {
    _realtimeSubscription?.cancel();
    _realtimeSubscription = _supabase
        .from('Users')
        .stream(primaryKey: ['id'])
        .listen(
          (users) => _usersController.add(users),
          onError: (Object error) {
            if (!mounted) return;
            setState(() {
              _serverError = error.toString();
              _isLoading = false;
            });
          },
        );
  }

  void toggleRealtime(bool? value) {
    if (value == null) return;

    setState(() {
      _isRealtimeEnabled = value;
      _serverError = null;
    });

    if (value) {
      setState(() {
        _isLoading = true;
      });
      subscribe();
    } else {
      _realtimeSubscription?.cancel();
      _realtimeSubscription = null;
      fetchData();
    }
  }

  Future<void> _insertIntoTable(String? username, String? passwd) async {
    final trimmedUsername = username?.trim() ?? '';
    final password = passwd ?? '';
    if (trimmedUsername.isEmpty || password.trim().isEmpty || _isSaving) {
      return;
    }

    setState(() {
      _isSaving = true;
      _serverError = null;
    });
    try {
      final passwordHash = sha256.convert(utf8.encode(password)).toString();
      await _supabase.from('Users').insert({
        'username': trimmedUsername,
        'password': passwordHash,
      });
      if (!mounted) return;
      if (!_isRealtimeEnabled) {
        await fetchData();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _serverError = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void deleteData(int? id) async {
    if (id == null) return;

    setState(() {
      _isSaving = true;
      _serverError = null;
    });

    try {
    await _supabase.from("Users").delete().eq('id', _users[id]['id']);

    if (!mounted) return;
      if (!_isRealtimeEnabled) {
        await fetchData();
      }

    }
      catch (error) {
      if (!mounted) return;
      setState(() {
        _serverError = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    _usersControllerSubscription?.cancel();
    _usersController.close();
    super.dispose();
  }

  void logout()
  {
     Supabase.instance.client.auth.signOut();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/supabase/auth');
        }
      });
      return;
  }

  Future<bool> canDeleteCheck() async
  {
    if (_supabase.auth.currentUser == null)
      {return false;}
    
    var rolePg = await _supabase.from("Roles").select('role').eq('id', _supabase.auth.currentUser!.id).maybeSingle();
    print(await _supabase.from("Roles").select('role'));
    print('\n');
  if (rolePg == null) {
    return false;
  }



    var role = rolePg['role'];

    return role == "admin";
  }


  bool _isAscending = false;

  void _sortUsers()
  {
    _isAscending = !_isAscending;
    setState(() {
      _isLoading = true;
    });

    _users.sort((a,b) {
      
      var aName = a['username']?.toString() ?? '';
      var bName = b['username']?.toString() ?? '';

      return _isAscending ? aName.compareTo(bName) : bName.compareTo(aName);
    });

     setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final String? username = _supabase.auth.currentUser?.userMetadata?['full_name'] ?? _supabase.auth.currentUser?.email;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 145, 178, 145),
        title: Row(
          spacing: 40,
          children: [
          Text(username ?? 'Error user', style: TextStyle(fontSize: 15),),
          IconButton(onPressed: logout, icon: Icon(Icons.logout))],
        ),
      ),
      body: SingleChildScrollView(child: Container(margin: EdgeInsets.all(10),
          padding: EdgeInsets.all(10),
        child: SizedBox(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Users',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
               Container(
                  width: double.infinity,
                  height: 300,
                  margin: const EdgeInsets.only(top: 8, bottom: 20),
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 222, 222, 222),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.black),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(mainAxisSize: MainAxisSize.min
                  ,children: [
                    Container(padding: EdgeInsets.only(left: 10), child:
                    Row(children: [
                      Text("Users"),
                      IconButton(
                      icon: Icon((_isAscending) ? Icons.arrow_upward : Icons.arrow_downward),
                      onPressed: _sortUsers,
                      tooltip: 'Сортировать по имени',
                      ),
                    ],)),
                    
                    Expanded(child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _users.isEmpty
                      ? Center(child: Text(_serverError ?? 'List is empty'))
                      : Scrollbar(
                          thumbVisibility: true,
                          controller: _scrollbarController,
                          child: ListView.builder(
                        
                            itemCount: _users.length,
                            itemBuilder: (context, index) {
                              return Material(child:ListTile(
                            
                                dense: true,
                                selected: selectedItemIndex == index,
                                selectedTileColor: Color.fromARGB(255, 144, 144, 144),
                                title:  Text(
          
                                  _users[index]['username']?.toString() ??
                                      'Unnamed user',
                                ),
                                onTap: () => 
                                {
                                  setState(() {
                                    selectedItemIndex = index;
                                  })
                                  
                                },
                              ));
                            },
                          ),
                        ),
          )])),
              
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Checkbox(
                    value: _isRealtimeEnabled,
                    onChanged: toggleRealtime,
                  ),
                  const Text('Realtime'),
                  const SizedBox(width: 24),
                  ElevatedButton(
                    onPressed: _isRealtimeEnabled || _isLoading
                        ? null
                        : fetchData,
                    child: const Text('Fetch'),
                  ),
                  if (_canDelete) 
    
                  ElevatedButton(
                    onPressed:  _isLoading
                        ? null
                        : () => { deleteData(selectedItemIndex) },
                    child: const Text('Delete'),
                  ),
                ],
              ),
              AddMenu(insert: _insertIntoTable),
              if (_serverError != null)
                Text(
                  _serverError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    ));
  }
}
