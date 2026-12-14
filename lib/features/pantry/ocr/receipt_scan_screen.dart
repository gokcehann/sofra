import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/providers/sofra_app_provider.dart';
import '../data/ingredient_catalog.dart';
import 'receipt_parser_service.dart';

class ReceiptScanScreen extends StatefulWidget {
  const ReceiptScanScreen({super.key});

  @override
  State<ReceiptScanScreen> createState() => _ReceiptScanScreenState();
}

class _ReceiptScanScreenState extends State<ReceiptScanScreen> {
  final _picker = ImagePicker();
  final _manualTextController = TextEditingController();

  bool _isProcessing = false;
  bool _isSaving = false;
  bool _showManualPaste = false;
  bool _showOtherLines = false;
  String? _statusError;
  String? _sourceLabel;

  List<ParsedReceiptItem> _parsedItems = [];
  final Set<String> _selectedKeys = {};

  @override
  void dispose() {
    _manualTextController.dispose();
    super.dispose();
  }

  Future<void> _scanFromSource(ImageSource source) async {
    setState(() {
      _isProcessing = true;
      _statusError = null;
    });

    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 88,
      );
      if (picked == null) {
        if (mounted) setState(() => _isProcessing = false);
        return;
      }

      final rawText =
          await ReceiptParserService.extractTextFromImagePath(picked.path);
      if (!mounted) return;

      _applyParsedText(
        rawText,
        sourceLabel:
            source == ImageSource.camera ? 'Kamera Taraması' : 'Galeri Fişi',
      );
    } on PlatformException catch (e) {
      debugPrint('OCR scan PlatformException (${e.code}): ${e.message}');
      if (!mounted) return;
      final message = switch (e.code) {
        'camera_access_denied' =>
          'Kamera izni verilmedi. Cihaz Ayarları > Uygulamalar > Kiler & Sofra > İzinler > Kamera yolundan izni açabilirsiniz.',
        'photo_access_denied' =>
          'Galeri izni verilmedi. Cihaz Ayarları > Uygulamalar > Kiler & Sofra > İzinler bölümünden fotoğraf iznini açabilirsiniz.',
        'no_available_camera' =>
          'Bu cihazda kullanılabilir bir kamera bulunamadı. Galeri veya örnek fiş ile devam edebilirsiniz.',
        _ =>
          'Kamera/galeri açılamadı (${e.code}). Uygulamayı yeniden başlatıp tekrar deneyin veya örnek fiş metnini kullanın.',
      };
      setState(() {
        _statusError = message;
      });
    } catch (e) {
      debugPrint('OCR scan error: $e');
      if (!mounted) return;
      setState(() {
        _statusError =
            'Fiş okunurken bir sorun oluştu ($e). Kamera/galeri iznini kontrol edebilir veya örnek fiş metniyle test edebilirsiniz.';
      });
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _runSampleReceipt() {
    _applyParsedText(
      ReceiptParserService.sampleReceiptText,
      sourceLabel: 'Örnek Market Fişi',
    );
  }

  void _runManualText() {
    final text = _manualTextController.text.trim();
    if (text.isEmpty) {
      setState(() => _statusError = 'Lütfen ayrıştırmak için fiş metni girin.');
      return;
    }
    FocusScope.of(context).unfocus();
    _applyParsedText(text, sourceLabel: 'Yapıştırılan Fiş Metni');
  }

  void _applyParsedText(String rawText, {required String sourceLabel}) {
    final items = ReceiptParserService.parseReceiptText(rawText);
    final matchedItems = items.where((e) => e.isCatalogMatched).toList();
    setState(() {
      _sourceLabel = sourceLabel;
      _parsedItems = items;
      // Only auto-select confirmed catalog food items; keep unrecognized OCR lines
      // unchecked inside the collapsible section so noise is never added by mistake.
      _selectedKeys
        ..clear()
        ..addAll(matchedItems.map((e) => e.ingredientKey));
      _showOtherLines = matchedItems.isEmpty && items.isNotEmpty;
      _statusError = items.isEmpty
          ? 'Fişte mutfak malzemesi tespit edilemedi. Daha net bir fotoğraf deneyin veya örnek fişi kullanın.'
          : null;
    });
  }

  Future<void> _editItemName(ParsedReceiptItem item) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _EditReceiptItemDialog(initialName: item.name),
    );

    if (newName == null || newName.isEmpty || !mounted) return;
    final catalogMatch = IngredientCatalog.findMatch(newName);
    final nextKey = catalogMatch?.ingredientKey ??
        IngredientCatalog.normalizeKey(newName);
    if (nextKey.isEmpty) return;

    setState(() {
      final wasSelected = _selectedKeys.remove(item.ingredientKey);
      final currentIdx = _parsedItems
          .indexWhere((e) => e.ingredientKey == item.ingredientKey);
      if (currentIdx < 0) return;

      final duplicateIdx = _parsedItems.indexWhere(
        (e) => e.ingredientKey == nextKey && e.ingredientKey != item.ingredientKey,
      );

      if (duplicateIdx >= 0) {
        // Merge with existing item of the same normalized key to avoid duplicates
        _parsedItems.removeAt(currentIdx);
        _selectedKeys.add(nextKey);
      } else {
        _parsedItems[currentIdx] = ParsedReceiptItem(
          ingredientKey: nextKey,
          name: catalogMatch?.name ?? newName,
          category: catalogMatch?.category ?? item.category,
          storageLocation: catalogMatch?.defaultStorage ?? item.storageLocation,
          isBasic: catalogMatch?.isBasic ?? item.isBasic,
          isCatalogMatched: catalogMatch != null || item.isCatalogMatched,
          rawLine: item.rawLine,
        );
        if (wasSelected || catalogMatch != null) {
          _selectedKeys.add(nextKey);
        }
      }
    });
  }

  void _toggleSelection(String key) {
    setState(() {
      if (_selectedKeys.contains(key)) {
        _selectedKeys.remove(key);
      } else {
        _selectedKeys.add(key);
      }
    });
  }

  void _removeParsedItem(ParsedReceiptItem item) {
    setState(() {
      _parsedItems.removeWhere((e) => e.ingredientKey == item.ingredientKey);
      _selectedKeys.remove(item.ingredientKey);
    });
  }

  Future<void> _saveSelectedToPantry() async {
    final selected = _parsedItems
        .where((item) => _selectedKeys.contains(item.ingredientKey))
        .toList();
    if (selected.isEmpty) return;

    setState(() => _isSaving = true);
    final addedCount =
        await context.read<SofraAppProvider>().addBatchPantryItems(
              selected
                  .map(
                    (e) => (
                      ingredientKey: e.ingredientKey,
                      name: e.name,
                      category: e.category,
                      storageLocation: e.storageLocation,
                      isBasic: e.isBasic,
                    ),
                  )
                  .toList(),
            );

    if (!mounted) return;
    setState(() => _isSaving = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$addedCount malzeme kilerine eklendi!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matchedItems =
        _parsedItems.where((item) => item.isCatalogMatched).toList();
    final otherItems =
        _parsedItems.where((item) => !item.isCatalogMatched).toList();
    final selectedCount = _parsedItems
        .where((item) => _selectedKeys.contains(item.ingredientKey))
        .length;
    final allMatchedSelected = matchedItems.isNotEmpty &&
        matchedItems.every((i) => _selectedKeys.contains(i.ingredientKey));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        title: const Text(
          'Fiş Tara (OCR)',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  // Source Selection Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: AppColors.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.receipt_long_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Market Fişini Tara',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Gıda ürünleri otomatik ayıklanır, onaylayıp tek tıkla kilere eklersin.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _isProcessing
                                    ? null
                                    : () => _scanFromSource(ImageSource.camera),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.photo_camera_outlined,
                                  size: 19,
                                ),
                                label: const Text(
                                  'Kamera',
                                  maxLines: 1,
                                  style: TextStyle(fontSize: 13.5),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _isProcessing
                                    ? null
                                    : () =>
                                        _scanFromSource(ImageSource.gallery),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 19,
                                ),
                                label: const Text(
                                  'Galeri',
                                  maxLines: 1,
                                  style: TextStyle(fontSize: 13.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _isProcessing ? null : _runSampleReceipt,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.goldSoft,
                            foregroundColor: AppColors.goldDark,
                            side: const BorderSide(
                              color: AppColors.goldBorder,
                              width: 1.2,
                            ),
                            minimumSize: const Size(double.infinity, 44),
                          ),
                          icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                          label: const Text('Örnek Fiş Metniyle Dene'),
                        ),
                        const SizedBox(height: 4),
                        TextButton.icon(
                          onPressed: _isProcessing
                              ? null
                              : () {
                                  setState(
                                    () => _showManualPaste = !_showManualPaste,
                                  );
                                },
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                          ),
                          icon: Icon(
                            _showManualPaste
                                ? Icons.expand_less_rounded
                                : Icons.edit_note_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _showManualPaste
                                ? 'Metin Alanını Gizle'
                                : 'Fiş Metnini Elle Yapıştır',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (_showManualPaste) ...[
                          const SizedBox(height: 6),
                          TextField(
                            controller: _manualTextController,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              hintText:
                                  'Fiş satırlarını buraya yapıştırın (Örn: DOMATES KG *45,00)...',
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: _isProcessing ? null : _runManualText,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryContainer,
                              minimumSize: const Size(double.infinity, 42),
                            ),
                            child: const Text('Metni Ayrıştır'),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (_isProcessing) ...[
                    const SizedBox(height: 24),
                    const Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(
                            color: AppColors.primary,
                            strokeWidth: 2.5,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Fiş metni okunuyor ve malzemeler ayrıştırılıyor...',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_statusError != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.errorSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.errorBorder),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.error,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _statusError!,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Parsed Results Confirmation List
                  if (_parsedItems.isNotEmpty && !_isProcessing) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _sourceLabel ?? 'Fiş Taraması Tamamlandı',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (matchedItems.isNotEmpty)
                                TextButton(
                                  onPressed: () {
                                    setState(() {
                                      if (allMatchedSelected) {
                                        for (final m in matchedItems) {
                                          _selectedKeys.remove(m.ingredientKey);
                                        }
                                      } else {
                                        _selectedKeys.addAll(
                                          matchedItems
                                              .map((e) => e.ingredientKey),
                                        );
                                      }
                                    });
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                  ),
                                  child: Text(
                                    allMatchedSelected
                                        ? 'Seçimi Kaldır'
                                        : 'Tümünü Seç',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.goldSoft,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusPill,
                                  ),
                                  border: Border.all(
                                    color: AppColors.goldBorder,
                                  ),
                                ),
                                child: Text(
                                  '${matchedItems.length} Malzeme Tespit Edildi',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.goldDark,
                                  ),
                                ),
                              ),
                              const Text(
                                'Kilere eklemek istediklerini seç',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Section 1: Confirmed / Catalog-Matched Food Items
                    ...matchedItems.map((item) => _buildItemTile(item)),

                    // Section 2: Collapsible Unrecognized / Other OCR Lines (Unchecked by default)
                    if (otherItems.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusCard),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            InkWell(
                              onTap: () {
                                setState(
                                  () => _showOtherLines = !_showOtherLines,
                                );
                              },
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusCard),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.filter_alt_outlined,
                                      size: 18,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Katalog Dışı Diğer Satırlar (${otherItems.length})',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      _showOtherLines
                                          ? Icons.expand_less_rounded
                                          : Icons.expand_more_rounded,
                                      color: AppColors.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_showOtherLines)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  0,
                                  10,
                                  10,
                                ),
                                child: Column(
                                  children: otherItems
                                      .map((item) => _buildItemTile(item))
                                      .toList(),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),

            // Fixed Bottom Confirm Bar
            if (_parsedItems.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _isSaving || selectedCount == 0
                          ? null
                          : _saveSelectedToPantry,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.kitchen_rounded, size: 20),
                      label: Text(
                        'Seçilenleri Kilere Ekle ($selectedCount Ürün)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed:
                          _isSaving ? null : () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                      ),
                      child: const Text('Vazgeç'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemTile(ParsedReceiptItem item) {
    final isSelected = _selectedKeys.contains(item.ingredientKey);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _toggleSelection(item.ingredientKey),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.4 : 1,
            ),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.surfaceRecessed,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: isSelected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _MetaTag(
                          text: item.category,
                          bg: AppColors.surfaceMuted,
                          fg: AppColors.textSecondary,
                        ),
                        _MetaTag(
                          text: item.storageLocation,
                          bg: AppColors.surfaceMuted,
                          fg: AppColors.textSecondary,
                        ),
                        if (item.isCatalogMatched)
                          const _MetaTag(
                            text: 'Tarif uyumlu',
                            bg: AppColors.successSoft,
                            fg: AppColors.success,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _editItemName(item),
                tooltip: 'Adı Düzenle',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(6),
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 19,
                  color: AppColors.textSecondary,
                ),
              ),
              IconButton(
                onPressed: () => _removeParsedItem(item),
                tooltip: 'Listeden Kaldır',
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(6),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditReceiptItemDialog extends StatefulWidget {
  const _EditReceiptItemDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditReceiptItemDialog> createState() => _EditReceiptItemDialogState();
}

class _EditReceiptItemDialogState extends State<_EditReceiptItemDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
      ),
      title: const Text(
        'Malzeme Adını Düzenle',
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          hintText: 'Örn: Yumurta, Domates',
        ),
        onSubmitted: (val) => Navigator.of(context).pop(val.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag({
    required this.text,
    required this.bg,
    required this.fg,
  });

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
