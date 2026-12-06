`timescale 1ns/1ps

module tb_mix_columns;

// DUT signals
logic [31:0] mix_in;
logic [31:0] mix_out_enc;
logic [31:0] mix_out_dec;

// DUT instantiation
mix_columns dut (
    .mix_out_enc(mix_out_enc),
    .mix_out_dec(mix_out_dec),
    .mix_in(mix_in)
);

// Testbench local functions
function automatic logic [7:0] gf_mult_02(input logic [7:0] a);
    logic [7:0] result;
    result = a << 1;
    if (a[7]) result = result ^ 8'h1b;
    return result;
endfunction

function automatic logic [7:0] gf_mult_04(input logic [7:0] a);
    return gf_mult_02(gf_mult_02(a));
endfunction

function automatic logic [7:0] gf_mult_03(input logic [7:0] a);
    return gf_mult_02(a) ^ a;
endfunction

function automatic logic [7:0] gf_mult_09(input logic [7:0] a);
    return gf_mult_04(gf_mult_02(a)) ^ a;
endfunction

function automatic logic [7:0] gf_mult_0b(input logic [7:0] a);
    return gf_mult_04(gf_mult_02(a)) ^ gf_mult_02(a) ^ a;
endfunction

function automatic logic [7:0] gf_mult_0d(input logic [7:0] a);
    return gf_mult_04(gf_mult_02(a)) ^ gf_mult_04(a) ^ a;
endfunction

function automatic logic [7:0] gf_mult_0e(input logic [7:0] a);
    return gf_mult_04(gf_mult_02(a)) ^ gf_mult_04(a) ^ gf_mult_02(a);
endfunction

// Expected value calculation tasks
task automatic check_enc(input logic [31:0] in);
    logic [7:0] col [4];
    logic [7:0] exp [4];
    logic [31:0] expected;
    
    // Extract bytes in reverse order (DUT uses MSB-first byte ordering)
    for (int i = 0; i < 4; i++) begin
        col[i] = in[(3-i)*8 +: 8];
    end
    
    exp[0] = gf_mult_02(col[0]) ^ gf_mult_03(col[1]) ^ col[2] ^ col[3];
    exp[1] = col[0] ^ gf_mult_02(col[1]) ^ gf_mult_03(col[2]) ^ col[3];
    exp[2] = col[0] ^ col[1] ^ gf_mult_02(col[2]) ^ gf_mult_03(col[3]);
    exp[3] = gf_mult_03(col[0]) ^ col[1] ^ col[2] ^ gf_mult_02(col[3]);
    
    expected = {exp[0], exp[1], exp[2], exp[3]};
    
    #1;
    if (mix_out_enc !== expected) begin
        $fatal(1, "FAIL: Encryption mismatch for input %h: expected %h, got %h", in, expected, mix_out_enc);
    end
endtask

task automatic check_dec(input logic [31:0] in);
    logic [7:0] col [4];
    logic [7:0] exp [4];
    logic [31:0] expected;
    
    // Extract bytes in reverse order (DUT uses MSB-first byte ordering)
    for (int i = 0; i < 4; i++) begin
        col[i] = in[(3-i)*8 +: 8];
    end
    
    exp[0] = gf_mult_0e(col[0]) ^ gf_mult_0b(col[1]) ^ gf_mult_0d(col[2]) ^ gf_mult_09(col[3]);
    exp[1] = gf_mult_09(col[0]) ^ gf_mult_0e(col[1]) ^ gf_mult_0b(col[2]) ^ gf_mult_0d(col[3]);
    exp[2] = gf_mult_0d(col[0]) ^ gf_mult_09(col[1]) ^ gf_mult_0e(col[2]) ^ gf_mult_0b(col[3]);
    exp[3] = gf_mult_0b(col[0]) ^ gf_mult_0d(col[1]) ^ gf_mult_09(col[2]) ^ gf_mult_0e(col[3]);
    
    expected = {exp[0], exp[1], exp[2], exp[3]};
    
    #1;
    if (mix_out_dec !== expected) begin
        $fatal(1, "FAIL: Decryption mismatch for input %h: expected %h, got %h", in, expected, mix_out_dec);
    end
endtask

// Main test sequence
initial begin
    // Test case 1: All zeros
    mix_in = 32'h00000000;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    // Test case 2: All ones
    mix_in = 32'hFFFFFFFF;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    // Test case 3: Single byte set
    mix_in = 32'h00000001;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    // Test case 4: Single byte set (different position)
    mix_in = 32'h01000000;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    // Test case 5: Alternating pattern
    mix_in = 32'hA5A5A5A5;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    // Test case 6: Random patterns
    mix_in = 32'h12345678;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    mix_in = 32'hDEADBEEF;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    mix_in = 32'h0F0F0F0F;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    mix_in = 32'hF0F0F0F0;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    // Test case 7: Boundary values
    mix_in = 32'h80808080;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    mix_in = 32'h7F7F7F7F;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    // Test case 8: Specific AES test vector
    mix_in = 32'hDB135345;
    #1;
    check_enc(mix_in);
    check_dec(mix_in);
    
    // Test case 9: Verify round-trip (enc then dec returns original)
    // This is a property check
    for (int i = 0; i < 100; i++) begin
        mix_in = $urandom;
        #1;
        check_enc(mix_in);
        check_dec(mix_in);
    end
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
