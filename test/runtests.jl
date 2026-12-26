using Test
using HTTP
using JSON3
using Sockets
using DocstringTranslationExoBackend: translate_with_exo

@testset "Chat completion request and response" begin
    prompts = String[]
    function respond(req)
        req.target == "/v1/chat/completions" || return HTTP.Response(404)
        push!(prompts, JSON3.read(req.body).messages[1].content)
        answer = length(prompts) == 1 ? "\"\"\"\n翻訳\n\"\"\"<end_of_turn>\n" : "\"\"\""
        HTTP.Response(200, JSON3.write((choices = [(message = (content = answer,),)],)))
    end
    port, listener = listenany(ip"127.0.0.1", 0)
    server = HTTP.serve!(respond, listener; verbose = false)
    try
        withenv("EXO_BASE_URL" => "http://127.0.0.1:$port/") do
            result = translate_with_exo("Hello", "Japanese")
            @test occursin("Japanese", only(prompts))
            @test strip(string(result)) == "翻訳"
            empty = translate_with_exo("Hi", "French", "test", doc -> "Custom $doc")
            @test last(prompts) == "Custom Hi"
            @test isempty(strip(string(empty)))
        end
    finally
        close(server)
    end
end
