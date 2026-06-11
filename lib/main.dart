import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const PokemonApp());
}

class PokemonApp extends StatelessWidget {
  const PokemonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pokémon API',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.red,
        useMaterial3: true,
      ),
      home: const PokemonPage(),
    );
  }
}

class PokemonPage extends StatefulWidget {
  const PokemonPage({super.key});

  @override
  State<PokemonPage> createState() => _PokemonPageState();
}

class _PokemonPageState extends State<PokemonPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  List<Map<String, dynamic>> _allPokemons = [];
  List<Map<String, dynamic>> _displayedPokemons = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 0;
  final int _itemsPerPage = 5;
  
  Future<Map<String, dynamic>>? _pokemonFuture;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadAllPokemons();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadAllPokemons() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final url = Uri.parse('https://pokeapi.co/api/v2/pokemon?limit=100');
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> results = data['results'];
        
        for (var pokemon in results) {
          final detailsUrl = Uri.parse(pokemon['url']);
          final detailsResponse = await http.get(detailsUrl);
          
          if (detailsResponse.statusCode == 200) {
            final details = jsonDecode(detailsResponse.body);
            _allPokemons.add(details);
          }
        }
        
        _loadMoreItems();
      }
    } catch (e) {
      print('Error loading pokemons: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _loadMoreItems() {
    if (!_hasMore) return;
    
    final start = _currentPage * _itemsPerPage;
    final end = start + _itemsPerPage;
    
    if (start >= _allPokemons.length) {
      setState(() {
        _hasMore = false;
      });
      return;
    }
    
    final newItems = _allPokemons.sublist(
      start, 
      end < _allPokemons.length ? end : _allPokemons.length
    );
    
    setState(() {
      _displayedPokemons.addAll(newItems);
      _currentPage++;
      if (_displayedPokemons.length >= _allPokemons.length) {
        _hasMore = false;
      }
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore && !_isSearching) {
        _loadMoreItems();
      }
    }
  }

  Future<Map<String, dynamic>> fetchPokemon(String name) async {
    final url = Uri.parse(
      'https://pokeapi.co/api/v2/pokemon/${name.toLowerCase()}',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('No se encontró el Pokémon');
    }
  }

  void searchPokemon() {
    final name = _controller.text.trim();

    if (name.isEmpty) {
      setState(() {
        _isSearching = false;
        _pokemonFuture = null;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _pokemonFuture = fetchPokemon(name);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pokémon API'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                labelText: 'Nombre del Pokémon',
                hintText: 'Ejemplo: pikachu, charizard, ditto',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: searchPokemon,
                ),
              ),
              onSubmitted: (_) => searchPokemon(),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: _isSearching 
                ? _buildSearchResult()
                : _buildPokemonList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPokemonList() {
    if (_isLoading && _displayedPokemons.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView.builder(
      controller: _scrollController,
      itemCount: _displayedPokemons.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _displayedPokemons.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return _buildPokemonCard(_displayedPokemons[index]);
      },
    );
  }

  Widget _buildSearchResult() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _pokemonFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: Text('Busca un Pokémon'),
          );
        }

        final pokemon = snapshot.data!;
        // Usamos SingleChildScrollView para permitir scroll cuando la información no entra en pantalla
        return SingleChildScrollView(
          child: _buildPokemonCard(pokemon),
        );
      },
    );
  }

  Widget _buildPokemonCard(Map<String, dynamic> pokemon) {
    final name = pokemon['name'];
    final image = pokemon['sprites']['front_default'];
    final height = pokemon['height'];
    final weight = pokemon['weight'];
    final baseExperience = pokemon['base_experience'];
    final abilities = pokemon['abilities'] as List;
    final types = pokemon['types'] as List;
    final stats = pokemon['stats'] as List;
    final species = pokemon['species']['name'];
    final isDefault = pokemon['is_default'] ?? true;
    final order = pokemon['order'];
    
    // Características principales en formato más compacto
    final List<Map<String, dynamic>> characteristics = [
      {'label': 'Altura', 'value': '${height / 10} m'},
      {'label': 'Peso', 'value': '${weight / 10} kg'},
      {'label': 'Exp. Base', 'value': baseExperience},
      {'label': 'Especie', 'value': species},
      {'label': 'ID', 'value': order},
      {'label': 'Principal', 'value': isDefault ? 'Sí' : 'No'},
      {'label': 'HP', 'value': stats[0]['base_stat']},
      {'label': 'Ataque', 'value': stats[1]['base_stat']},
      {'label': 'Defensa', 'value': stats[2]['base_stat']},
      {'label': 'A. Especial', 'value': stats[3]['base_stat']},
      {'label': 'D. Especial', 'value': stats[4]['base_stat']},
      {'label': 'Velocidad', 'value': stats[5]['base_stat']},
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(6), // Padding más compacto
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagen y nombre en fila
            Row(
              children: [
                Image.network(
                  image,
                  height: 80,
                  width: 80,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name.toString().toUpperCase(),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(thickness: 1),
            
            // Tipos y habilidades en chips compactos
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...types.map((t) => Chip(
                  label: Text(t['type']['name']),
                  backgroundColor: Colors.red[200],
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                )),
                const SizedBox(width: 8),
                ...abilities.map((a) => Chip(
                  label: Text(a['ability']['name']),
                  backgroundColor: Colors.blue[200],
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                )),
              ],
            ),
            const SizedBox(height: 8),
            
            // Características en grid más compacto
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 6.6,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: characteristics.length,
              itemBuilder: (context, index) {
                final char = characteristics[index];
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.grey[500]!),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${char['label']}:',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          char['value'].toString(),
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}