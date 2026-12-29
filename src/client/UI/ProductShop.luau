--!strict
-- Robux products in our own menus: which are on sale, and Roblox's purchase
-- prompt. What a purchase gives is decided on the server (CareerService).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local ProductShop = {}

type Product = { read productId: number? }

-- The products that are on sale right now, with their price in Robux. One that is
-- off sale, or whose info cannot be fetched, is left out rather than shown as a
-- button that only produces Roblox's "not for sale" error. Yields.
function ProductShop.onSale<T>(products: { T & Product }): { { product: T & Product, price: number? } }
	local out = {}
	for _, product in products do
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(product.productId :: number, Enum.InfoType.Product)
		end)
		if ok and info.IsForSale == true then
			table.insert(out, { product = product, price = tonumber(info.PriceInRobux) })
		end
	end
	return out
end

function ProductShop.buy(productId: number)
	MarketplaceService:PromptProductPurchase(Players.LocalPlayer, productId)
end

return ProductShop
