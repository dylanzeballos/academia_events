import 'package:flutter/material.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import '../../core/theme/app_colors.dart';

class CleanMapTileLayer extends StatefulWidget {
  const CleanMapTileLayer({super.key});

  @override
  State<CleanMapTileLayer> createState() => _CleanMapTileLayerState();
}

class _CleanMapTileLayerState extends State<CleanMapTileLayer> {
  String? _styleName;
  late Future<Style> _styleFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final styleName = Theme.of(context).brightness == Brightness.dark
        ? 'dark'
        : 'positron';
    if (styleName != _styleName) {
      _styleName = styleName;
      _styleFuture = StyleReader(
        uri: 'https://tiles.openfreemap.org/styles/$styleName',
      ).read();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Style>(
      future: _styleFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'No se pudo cargar el mapa.',
              style: TextStyle(color: AppColors.error),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final style = snapshot.data!;
        return VectorTileLayer(
          tileProviders: style.providers,
          theme: style.theme.copyWith(id: 'openfreemap-$_styleName'),
          sprites: style.sprites,
          maximumZoom: 20,
        );
      },
    );
  }
}
