
public with sharing class OrderShippingService {

    public static void updateAssetStatus(
        List<Order> newOrders,
        Map<Id, Order> oldOrderMap
    ) {

        Set<Id> shippedOrderIds = new Set<Id>();
        Map<Id, Date> orderShipDateMap = new Map<Id, Date>();

        if (newOrders == null || oldOrderMap == null) {
            return;
        }

        // 1. Identify newly shipped Orders
        for (Order ord : newOrders) {

            Order oldOrd = oldOrderMap.get(ord.Id);

            if (oldOrd != null &&
                oldOrd.Status != 'Shipped' &&
                ord.Status == 'Shipped') {

                shippedOrderIds.add(ord.Id);

                orderShipDateMap.put(
                    ord.Id,
                    ord.Ship_Date__c != null
                        ? ord.Ship_Date__c
                        : Date.today()
                );
            }
        }

        if (shippedOrderIds.isEmpty()) {
            return;
        }

        // 2. Retrieve related Assets using explicit bind variables
        Map<String, Object> queryBinds = new Map<String, Object>{
            'orderIds' => shippedOrderIds
        };

        List<Asset> relatedAssets = Database.queryWithBinds(
            'SELECT Id, Status, Actual_Ship_Date__c, Source_Order__c ' +
            'FROM Asset ' +
            'WHERE Source_Order__c IN :orderIds',
            queryBinds,
            AccessLevel.USER_MODE
        );

        // 3. Prepare Asset updates
        List<Asset> assetsToUpdate = new List<Asset>();

        for (Asset ast : relatedAssets) {

            ast.Status = 'Shipped';

            ast.Actual_Ship_Date__c =
                orderShipDateMap.get(ast.Source_Order__c);

            assetsToUpdate.add(ast);
        }

        // 4. Update all Assets in a single transaction
        if (!assetsToUpdate.isEmpty()) {
            Database.update(
                assetsToUpdate,
                true,
                AccessLevel.USER_MODE
            );
        }
    }
}
