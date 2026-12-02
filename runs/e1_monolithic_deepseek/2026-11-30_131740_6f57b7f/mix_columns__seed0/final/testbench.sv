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

// Testbench local functions for expected calculations
function automatic logic [7:0] gf_mult_02(input logic [7:0] a);
    logic [7:0] result;
    result = {a[6:0], 1'b0};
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

// Expected encryption output - DUT uses mix_in[31:24] as first column byte
function automatic logic [31:0] expected_enc(input logic [31:0] in);
    logic [7:0] b0, b1, b2, b3;
    logic [7:0] e0, e1, e2, e3;
    b0 = in[31:24];
    b1 = in[23:16];
    b2 = in[15:8];
    b3 = in[7:0];
    
    e0 = gf_mult_02(b0) ^ gf_mult_03(b1) ^ b2 ^ b3;
    e1 = b0 ^ gf_mult_02(b1) ^ gf_mult_03(b2) ^ b3;
    e2 = b0 ^ b1 ^ gf_mult_02(b2) ^ gf_mult_03(b3);
    e3 = gf_mult_03(b0) ^ b1 ^ b2 ^ gf_mult_02(b3);
    
    return {e0, e1, e2, e3};
endfunction

// Expected decryption output - DUT uses mix_in[31:24] as first column byte
function automatic logic [31:0] expected_dec(input logic [31:0] in);
    logic [7:0] b0, b1, b2, b3;
    logic [7:0] d0, d1, d2, d3;
    b0 = in[31:24];
    b1 = in[23:16];
    b2 = in[15:8];
    b3 = in[7:0];
    
    d0 = gf_mult_0e(b0) ^ gf_mult_0b(b1) ^ gf_mult_0d(b2) ^ gf_mult_09(b3);
    d1 = gf_mult_09(b0) ^ gf_mult_0e(b1) ^ gf_mult_0b(b2) ^ gf_mult_0d(b3);
    d2 = gf_mult_0d(b0) ^ gf_mult_09(b1) ^ gf_mult_0e(b2) ^ gf_mult_0b(b3);
    d3 = gf_mult_0b(b0) ^ gf_mult_0d(b1) ^ gf_mult_09(b2) ^ gf_mult_0e(b3);
    
    return {d0, d1, d2, d3};
endfunction

// Test task
task automatic run_test(input logic [31:0] test_input, input int test_id);
    logic [31:0] exp_enc, exp_dec;
    #1; // Small delay for combinational settling
    exp_enc = expected_enc(test_input);
    exp_dec = expected_dec(test_input);
    
    if (mix_out_enc !== exp_enc) begin
        $display("FAIL: Test %0d encryption mismatch", test_id);
        $display("  Input:    %08h", test_input);
        $display("  Expected: %08h", exp_enc);
        $display("  Got:      %08h", mix_out_enc);
        $fatal(1, "FAIL: Encryption mismatch");
    end
    
    if (mix_out_dec !== exp_dec) begin
        $display("FAIL: Test %0d decryption mismatch", test_id);
        $display("  Input:    %08h", test_input);
        $display("  Expected: %08h", exp_dec);
        $display("  Got:      %08h", mix_out_dec);
        $fatal(1, "FAIL: Decryption mismatch");
    end
endtask

// Main test sequence
initial begin
    // Test 1: All zeros
    mix_in = 32'h00000000;
    run_test(mix_in, 1);
    
    // Test 2: All ones
    mix_in = 32'hFFFFFFFF;
    run_test(mix_in, 2);
    
    // Test 3: Alternating pattern
    mix_in = 32'hAAAAAAAA;
    run_test(mix_in, 3);
    
    // Test 4: Reverse alternating
    mix_in = 32'h55555555;
    run_test(mix_in, 4);
    
    // Test 5: Incrementing bytes
    mix_in = 32'h03020100;
    run_test(mix_in, 5);
    
    // Test 6: Decrementing bytes
    mix_in = 32'hFCFDFEFF;
    run_test(mix_in, 6);
    
    // Test 7: Random pattern 1
    mix_in = 32'hA1B2C3D4;
    run_test(mix_in, 7);
    
    // Test 8: Random pattern 2
    mix_in = 32'h1F2E3D4C;
    run_test(mix_in, 8);
    
    // Test 9: Boundary values (0x00, 0x01, 0xFE, 0xFF)
    mix_in = 32'hFFFE0100;
    run_test(mix_in, 9);
    
    // Test 10: Another boundary set
    mix_in = 32'h0100FFFE;
    run_test(mix_in, 10);
    
    // Test 11: Known AES test vector (from FIPS-197)
    mix_in = 32'hDB132D4A;  // First column of state after ShiftRows in example
    run_test(mix_in, 11);
    
    // Test 12: Another known vector
    mix_in = 32'hD4BF5D30;
    run_test(mix_in, 12);
    
    // Test 13: Single byte set
    mix_in = 32'h00000001;
    run_test(mix_in, 13);
    
    // Test 14: Single byte set high
    mix_in = 32'h01000000;
    run_test(mix_in, 14);
    
    // Test 15: All bytes 0x80
    mix_in = 32'h80808080;
    run_test(mix_in, 15);
    
    // Test 16: All bytes 0x1B (irreducible polynomial)
    mix_in = 32'h1B1B1B1B;
    run_test(mix_in, 16);
    
    // Test 17: All bytes 0x36
    mix_in = 32'h36363636;
    run_test(mix_in, 17);
    
    // Test 18: Mixed high bits
    mix_in = 32'hF0F0F0F0;
    run_test(mix_in, 18);
    
    // Test 19: Mixed low bits
    mix_in = 32'h0F0F0F0F;
    run_test(mix_in, 19);
    
    // Test 20: Random pattern 3
    mix_in = 32'h6A09E667;
    run_test(mix_in, 20);
    
    // Test 21: Random pattern 4
    mix_in = 32'hBB67AE85;
    run_test(mix_in, 21);
    
    // Test 22: Random pattern 5
    mix_in = 32'h3C6EF372;
    run_test(mix_in, 22);
    
    // Test 23: Random pattern 6
    mix_in = 32'hA54FF53A;
    run_test(mix_in, 23);
    
    // Test 24: Random pattern 7
    mix_in = 32'h510E527F;
    run_test(mix_in, 24);
    
    // Test 25: Random pattern 8
    mix_in = 32'h9B05688C;
    run_test(mix_in, 25);
    
    // Test 26: Random pattern 9
    mix_in = 32'h1F83D9AB;
    run_test(mix_in, 26);
    
    // Test 27: Random pattern 10
    mix_in = 32'h5BE0CD19;
    run_test(mix_in, 27);
    
    // Test 28: All 0x10
    mix_in = 32'h10101010;
    run_test(mix_in, 28);
    
    // Test 29: All 0x20
    mix_in = 32'h20202020;
    run_test(mix_in, 29);
    
    // Test 30: All 0x40
    mix_in = 32'h40404040;
    run_test(mix_in, 30);
    
    // Test 31: All 0x80
    mix_in = 32'h80808080;
    run_test(mix_in, 31);
    
    // Test 32: All 0xFF
    mix_in = 32'hFFFFFFFF;
    run_test(mix_in, 32);
    
    // Test 33: Sequential bytes
    mix_in = 32'h0F0E0D0C;
    run_test(mix_in, 33);
    
    // Test 34: Sequential bytes reverse
    mix_in = 32'h0C0D0E0F;
    run_test(mix_in, 34);
    
    // Test 35: Random pattern 11
    mix_in = 32'h243F6A88;
    run_test(mix_in, 35);
    
    // Test 36: Random pattern 12
    mix_in = 32'h85A308D3;
    run_test(mix_in, 36);
    
    // Test 37: Random pattern 13
    mix_in = 32'h13198A2E;
    run_test(mix_in, 37);
    
    // Test 38: Random pattern 14
    mix_in = 32'h03707344;
    run_test(mix_in, 38);
    
    // Test 39: Random pattern 15
    mix_in = 32'hA4093822;
    run_test(mix_in, 39);
    
    // Test 40: Random pattern 16
    mix_in = 32'h299F31D0;
    run_test(mix_in, 40);
    
    // Test 41: Random pattern 17
    mix_in = 32'h082EFA98;
    run_test(mix_in, 41);
    
    // Test 42: Random pattern 18
    mix_in = 32'hEC4E6C89;
    run_test(mix_in, 42);
    
    // Test 43: Random pattern 19
    mix_in = 32'h452821E6;
    run_test(mix_in, 43);
    
    // Test 44: Random pattern 20
    mix_in = 32'h38D01377;
    run_test(mix_in, 44);
    
    // Test 45: Random pattern 21
    mix_in = 32'hBE5466CF;
    run_test(mix_in, 45);
    
    // Test 46: Random pattern 22
    mix_in = 32'h34E90C6C;
    run_test(mix_in, 46);
    
    // Test 47: Random pattern 23
    mix_in = 32'hC0AC29B7;
    run_test(mix_in, 47);
    
    // Test 48: Random pattern 24
    mix_in = 32'hC97C50DD;
    run_test(mix_in, 48);
    
    // Test 49: Random pattern 25
    mix_in = 32'h3F84D5B5;
    run_test(mix_in, 49);
    
    // Test 50: Random pattern 26
    mix_in = 32'hB5470917;
    run_test(mix_in, 50);
    
    // Test 51: Random pattern 27
    mix_in = 32'h9216D5D9;
    run_test(mix_in, 51);
    
    // Test 52: Random pattern 28
    mix_in = 32'h8979FB1B;
    run_test(mix_in, 52);
    
    // Test 53: Random pattern 29
    mix_in = 32'hD1310BA6;
    run_test(mix_in, 53);
    
    // Test 54: Random pattern 30
    mix_in = 32'h98DFB5AC;
    run_test(mix_in, 54);
    
    // Test 55: Random pattern 31
    mix_in = 32'h2FFD72DB;
    run_test(mix_in, 55);
    
    // Test 56: Random pattern 32
    mix_in = 32'hD01ADFB7;
    run_test(mix_in, 56);
    
    // Test 57: Random pattern 33
    mix_in = 32'hB8E1AFED;
    run_test(mix_in, 57);
    
    // Test 58: Random pattern 34
    mix_in = 32'h6A267E96;
    run_test(mix_in, 58);
    
    // Test 59: Random pattern 35
    mix_in = 32'hBA7C9045;
    run_test(mix_in, 59);
    
    // Test 60: Random pattern 36
    mix_in = 32'hF12C7F99;
    run_test(mix_in, 60);
    
    // Test 61: Random pattern 37
    mix_in = 32'h24A19947;
    run_test(mix_in, 61);
    
    // Test 62: Random pattern 38
    mix_in = 32'hB3916CF7;
    run_test(mix_in, 62);
    
    // Test 63: Random pattern 39
    mix_in = 32'h0801F2E2;
    run_test(mix_in, 63);
    
    // Test 64: Random pattern 40
    mix_in = 32'h858EFC16;
    run_test(mix_in, 64);
    
    // Test 65: Random pattern 41
    mix_in = 32'h636920D8;
    run_test(mix_in, 65);
    
    // Test 66: Random pattern 42
    mix_in = 32'h71574E69;
    run_test(mix_in, 66);
    
    // Test 67: Random pattern 43
    mix_in = 32'hA458FEA3;
    run_test(mix_in, 67);
    
    // Test 68: Random pattern 44
    mix_in = 32'hF4933D7E;
    run_test(mix_in, 68);
    
    // Test 69: Random pattern 45
    mix_in = 32'h0D95748F;
    run_test(mix_in, 69);
    
    // Test 70: Random pattern 46
    mix_in = 32'h728EB658;
    run_test(mix_in, 70);
    
    // Test 71: Random pattern 47
    mix_in = 32'h718BCD58;
    run_test(mix_in, 71);
    
    // Test 72: Random pattern 48
    mix_in = 32'h82154AEE;
    run_test(mix_in, 72);
    
    // Test 73: Random pattern 49
    mix_in = 32'h7B54A41D;
    run_test(mix_in, 73);
    
    // Test 74: Random pattern 50
    mix_in = 32'hC25A59B5;
    run_test(mix_in, 74);
    
    // Test 75: Random pattern 51
    mix_in = 32'h9C30D539;
    run_test(mix_in, 75);
    
    // Test 76: Random pattern 52
    mix_in = 32'h2AF26013;
    run_test(mix_in, 76);
    
    // Test 77: Random pattern 53
    mix_in = 32'hC5D1B023;
    run_test(mix_in, 77);
    
    // Test 78: Random pattern 54
    mix_in = 32'h286085F0;
    run_test(mix_in, 78);
    
    // Test 79: Random pattern 55
    mix_in = 32'hCA417918;
    run_test(mix_in, 79);
    
    // Test 80: Random pattern 56
    mix_in = 32'hB8DB38EF;
    run_test(mix_in, 80);
    
    // Test 81: Random pattern 57
    mix_in = 32'h8E79DCB0;
    run_test(mix_in, 81);
    
    // Test 82: Random pattern 58
    mix_in = 32'h603A180E;
    run_test(mix_in, 82);
    
    // Test 83: Random pattern 59
    mix_in = 32'h6C9E0E8B;
    run_test(mix_in, 83);
    
    // Test 84: Random pattern 60
    mix_in = 32'hB01E8A3E;
    run_test(mix_in, 84);
    
    // Test 85: Random pattern 61
    mix_in = 32'hD71577C1;
    run_test(mix_in, 85);
    
    // Test 86: Random pattern 62
    mix_in = 32'hBD314B27;
    run_test(mix_in, 86);
    
    // Test 87: Random pattern 63
    mix_in = 32'h78AF2FDA;
    run_test(mix_in, 87);
    
    // Test 88: Random pattern 64
    mix_in = 32'h55605C60;
    run_test(mix_in, 88);
    
    // Test 89: Random pattern 65
    mix_in = 32'hE65525F3;
    run_test(mix_in, 89);
    
    // Test 90: Random pattern 66
    mix_in = 32'hAA55AB94;
    run_test(mix_in, 90);
    
    // Test 91: Random pattern 67
    mix_in = 32'h57489862;
    run_test(mix_in, 91);
    
    // Test 92: Random pattern 68
    mix_in = 32'h63E81440;
    run_test(mix_in, 92);
    
    // Test 93: Random pattern 69
    mix_in = 32'h55CA396A;
    run_test(mix_in, 93);
    
    // Test 94: Random pattern 70
    mix_in = 32'h2AAB10B6;
    run_test(mix_in, 94);
    
    // Test 95: Random pattern 71
    mix_in = 32'hB4CC5C34;
    run_test(mix_in, 95);
    
    // Test 96: Random pattern 72
    mix_in = 32'h1141E8CE;
    run_test(mix_in, 96);
    
    // Test 97: Random pattern 73
    mix_in = 32'hA15486AF;
    run_test(mix_in, 97);
    
    // Test 98: Random pattern 74
    mix_in = 32'h7C72E993;
    run_test(mix_in, 98);
    
    // Test 99: Random pattern 75
    mix_in = 32'hB3EE1411;
    run_test(mix_in, 99);
    
    // Test 100: Random pattern 76
    mix_in = 32'h636FBC2A;
    run_test(mix_in, 100);
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
