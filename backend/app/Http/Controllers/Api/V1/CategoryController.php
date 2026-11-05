<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\CategoryResource;
use App\Models\Category;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/**
 * @group Cafes
 *
 * @authenticated
 */
class CategoryController extends Controller
{
    /**
     * List categories
     *
     * The four categories, in display order.
     *
     * @response 200 {"data":[{"id":1,"name":"Kafe","slug":"kafe"},{"id":2,"name":"Warkop","slug":"warkop"},{"id":3,"name":"Warmindo","slug":"warmindo"},{"id":4,"name":"Lainnya","slug":"lainnya"}]}
     */
    public function index(): AnonymousResourceCollection
    {
        return CategoryResource::collection(Category::orderBy('sort_order')->get());
    }
}
