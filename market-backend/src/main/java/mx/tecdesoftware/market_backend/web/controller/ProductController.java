package mx.tecdesoftware.market_backend.web.controller;

import io.swagger.v3.oas.annotations.Operation;

import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.ExampleObject;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.tags.Tag;
import mx.tecdesoftware.market_backend.domain.Product;
import mx.tecdesoftware.market_backend.domain.service.ProductService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/products")
@CrossOrigin(origins = "*")
@Tag(name= "Product", description = "Manage products in the store")
public class ProductController {

    @Autowired
    private ProductService productService;

    // GET: todos los productos


    @GetMapping("")
    @Operation(summary =  "Get all products", description = "Return a list of all available products")
    @ApiResponse(responseCode = "200", description = "Successful retrieval of products")
    @ApiResponse(responseCode = "500", description = "Internal server error")
    public ResponseEntity<List<Product>> getAll() {
        return ResponseEntity.ok(productService.getAll());
    }


    @GetMapping("/{id}")
    @Operation(summary =  "Get product by ID", description = "Return a product by its ID if it exits")
    @ApiResponse(responseCode = "200", description = "Product found")
    @ApiResponse(responseCode = "404", description = "Product not found")
    @ApiResponse(responseCode = "500", description = "Internal server error")
    public ResponseEntity<Product> getProduct(@Parameter(description = "ID of the product to be retrieved", example = "7", required = true)  @PathVariable("id") int productId) {

        return productService.getProduct(productId) // devuelve Optional<Product>
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @GetMapping("/category/{categoryId}")
    @Operation(summary =  "Get product by category", description = "Return all products in a specific category")
    @ApiResponse(responseCode = "200", description = "Product(s) found in the category")
    @ApiResponse(responseCode = "404", description = "Product(s) not found in the category")
    @ApiResponse(responseCode = "500", description = "Internal server error")
    public ResponseEntity<List<Product>> getByCategory(@Parameter(description = " Category ID ", example = "7", required = true) @PathVariable("categoryId") int categoryId) {
        return productService.getByCategory(categoryId) // devuelve Optional<List<Product>>
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping("")
    @Operation(summary =  "Create a new product", description = "Register a new product and return it", requestBody = @io.swagger.v3.oas.annotations.parameters.RequestBody(
            required = true, content =  @Content(
                    examples = @ExampleObject(
                     name = "Example Product",
                     value =
                     """
                     {
                       "name": "Helado",
                       "categoryId": 5,
                       "price": "19.50",
                       "stock": 300,
                       "active": true
                     }
                     """
    )
    )))
    @ApiResponse(responseCode = "201", description = "Product created successfully")
    @ApiResponse(responseCode = "400", description = "Invalid product data")
    @ApiResponse(responseCode = "401", description = "Unauthorized")
    @ApiResponse(responseCode = "403", description = "Forbidden")
    @ApiResponse(responseCode = "409", description = "Product conflict (duplicate code or SKU)")
    @ApiResponse(responseCode = "500", description = "Internal server error")
    public ResponseEntity<Product> save(@RequestBody Product product) {
        return ResponseEntity.ok(productService.save(product));
    }

    @PutMapping("/{id}")
    @Operation(summary = "Update an existing product", description = "Update a product by its ID and return it")
    @ApiResponse(responseCode = "200", description = "Product updated successfully")
    @ApiResponse(responseCode = "404", description = "Product not found")
    public ResponseEntity<Product> update(@PathVariable("id") int productId, @RequestBody Product product) {
        if (productService.getProduct(productId).isEmpty()) {
            return ResponseEntity.notFound().build();
        }
        product.setProductId(productId);
        return ResponseEntity.ok(productService.save(product));
    }

    @DeleteMapping("/{id}")
    @Operation(summary =  "Get product by ID", description = "Return a product by its ID if it exits")
    @ApiResponse(responseCode = "200", description = "Product deleted successfully")
    @ApiResponse(responseCode = "400", description = "Invalid product ID")
    @ApiResponse(responseCode = "401", description = "Unauthorized")
    @ApiResponse(responseCode = "403", description = "Forbidden")
    @ApiResponse(responseCode = "404", description = "Product not found")
    @ApiResponse(responseCode = "500", description = "Internal server error")
    public ResponseEntity delete(@Parameter(description = "ID of the product to be deleted", example = "7", required = true)@PathVariable("id") int productId) {
        return ResponseEntity.ok(productService.delete(productId));
    }
}

