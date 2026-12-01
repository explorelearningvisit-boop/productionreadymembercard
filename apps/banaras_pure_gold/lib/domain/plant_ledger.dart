/// Integer-safe plant ledger primitives. Monetary values are stored as paise.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.ratePaise,
    required this.openingStock,
    required this.stockUnit,
    this.isSaleable = true,
    this.costPaise,
    this.reorderAt = 0,
  });

  final String id;
  final String name;
  final String category;
  final String unit;
  final int ratePaise;
  final double openingStock;
  final String stockUnit;
  final bool isSaleable;
  final int? costPaise;
  final double reorderAt;
}

class CartLine {
  const CartLine({
    required this.product,
    required this.quantity,
    this.unitRatePaise,
    this.standardRatePaise,
    this.priceOverrideReason = '',
  });

  final Product product;
  final double quantity;
  final int? unitRatePaise;
  final int? standardRatePaise;
  final String priceOverrideReason;

  int get appliedRatePaise => unitRatePaise ?? product.ratePaise;
  int get listRatePaise => standardRatePaise ?? product.ratePaise;
  int get amountPaise => (appliedRatePaise * quantity).round();
  int get rateDifferencePaise {
    final difference = listRatePaise - appliedRatePaise;
    return difference <= 0 ? 0 : (difference * quantity).round();
  }

  int? get costTotalPaise {
    final cost = product.costPaise;
    return cost == null ? null : (cost * quantity).round();
  }
}

class SaleRecord {
  const SaleRecord({
    required this.id,
    required this.createdAt,
    required this.lines,
    required this.customer,
    required this.totalPaise,
    required this.receivedPaise,
    required this.source,
    this.discountPaise = 0,
  });

  final String id;
  final DateTime createdAt;
  final List<CartLine> lines;
  final String customer;
  final int totalPaise;
  final int receivedPaise;
  final String source;
  final int discountPaise;

  int get outstandingPaise => totalPaise - receivedPaise;
  double get units => lines.fold(0.0, (sum, line) => sum + line.quantity);
  int? get costPaise {
    var total = 0;
    for (final line in lines) {
      final lineCost = line.costTotalPaise;
      if (lineCost == null) return null;
      total += lineCost;
    }
    return total;
  }

  int? get contributionPaise {
    final cost = costPaise;
    return cost == null ? null : totalPaise - cost;
  }
}

class MarketRateRecord {
  const MarketRateRecord({
    required this.material,
    required this.ratePaise,
    required this.unit,
    required this.effectiveAt,
    required this.source,
    required this.isVerified,
  });

  final String material;
  final int ratePaise;
  final String unit;
  final DateTime effectiveAt;
  final String source;
  final bool isVerified;
}

class StockEquation {
  const StockEquation({
    required this.opening,
    required this.inward,
    required this.production,
    required this.consumption,
    required this.sales,
    required this.adjustments,
  });

  final int opening;
  final int inward;
  final int production;
  final int consumption;
  final int sales;
  final int adjustments;

  int get closing =>
      opening + inward + production - consumption - sales + adjustments;
}

class ProductionYield {
  const ProductionYield({
    required this.seedInputKg,
    required this.oilOutputKg,
    required this.oilOutputLitres,
    required this.khaliOutputKg,
    this.processLossKg = 0,
  });

  final double seedInputKg;
  final double oilOutputKg;
  final double oilOutputLitres;
  final double khaliOutputKg;
  final double processLossKg;

  double get recoveryPercent =>
      seedInputKg <= 0 ? 0 : oilOutputKg / seedInputKg * 100;

  double get materialLossKg => processLossKg;

  double get materialLossPercent =>
      seedInputKg <= 0 ? 0 : materialLossKg / seedInputKg * 100;
}

class PlantLedgerMath {
  const PlantLedgerMath._();

  static int invoiceTotal(List<CartLine> lines) =>
      lines.fold(0, (sum, line) => sum + line.amountPaise);

  static int outstanding(int invoicePaise, int receivedPaise) {
    if (receivedPaise < 0 || receivedPaise > invoicePaise) {
      throw ArgumentError('Received amount must be between zero and invoice total.');
    }
    return invoicePaise - receivedPaise;
  }

  static int? contribution(List<CartLine> lines) {
    var cost = 0;
    for (final line in lines) {
      final lineCost = line.costTotalPaise;
      if (lineCost == null) return null;
      cost += lineCost;
    }
    return invoiceTotal(lines) - cost;
  }

  static double? marginPercent(List<CartLine> lines) {
    final revenue = invoiceTotal(lines);
    final result = contribution(lines);
    if (result == null || revenue == 0) return null;
    return result / revenue * 100;
  }

  static int stockClosing(StockEquation equation) => equation.closing;

  static void validateSale({
    required int invoicePaise,
    required int receivedPaise,
  }) {
    if (invoicePaise <= 0) {
      throw ArgumentError('Invoice total must be greater than zero.');
    }
    if (receivedPaise < 0 || receivedPaise > invoicePaise) {
      throw ArgumentError('Payment must be between zero and invoice total.');
    }
  }

  static void validateProduction(ProductionYield batch) {
    if (batch.seedInputKg <= 0 ||
        batch.oilOutputKg < 0 ||
        batch.oilOutputLitres < 0 ||
        batch.khaliOutputKg < 0 ||
        batch.processLossKg < 0) {
      throw ArgumentError('Production quantities are invalid.');
    }
    final accountedMass = batch.oilOutputKg +
        batch.khaliOutputKg +
        batch.processLossKg;
    if ((accountedMass - batch.seedInputKg).abs() > 0.005) {
      throw ArgumentError(
        'Seed input must reconcile to oil weight + khali weight + recorded process loss.',
      );
    }
  }
}
