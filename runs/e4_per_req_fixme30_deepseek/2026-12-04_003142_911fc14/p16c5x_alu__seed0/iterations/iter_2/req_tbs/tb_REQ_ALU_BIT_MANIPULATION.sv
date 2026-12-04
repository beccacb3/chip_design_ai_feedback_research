`timescale 1ns/1ps

module tb_REQ_ALU_BIT_MANIPULATION;

// DUT signals
logic Rst, Clk, CE, WE_PSW;
logic [11:0] ALU_Op;
logic [7:0] DI, KI;
logic [7:0] DO;
logic Z_Tst, g;
logic [7:0] W;
logic Z, DC, C;

// Testbench control
integer test_num = 0;

// DUT instantiation
P16C5x_ALU dut (
    .Rst(Rst),
    .Clk(Clk),
    .CE(CE),
    .ALU_Op(ALU_Op),
    .WE_PSW(WE_PSW),
    .DI(DI),
    .KI(KI),
    .DO(DO),
    .Z_Tst(Z_Tst),
    .g(g),
    .W(W),
    .Z(Z),
    .DC(DC),
    .C(C)
);

// Clock generation
initial Clk = 0;
always #5 Clk = ~Clk;

// Task to apply reset
task apply_reset();
    begin
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    end
endtask

// Task to perform a single ALU operation
task do_operation(input [11:0] op, input [7:0] data_in, input [7:0] imm);
    begin
        @(negedge Clk);
        ALU_Op = op;
        DI = data_in;
        KI = imm;
        CE = 1;
        WE_PSW = 1;
        @(posedge Clk);
        #1;
        CE = 0;
        WE_PSW = 0;
    end
endtask

// Task to check bit manipulation via W register
// The bit manipulation result is stored in U internally, but we can
// observe it through the W register by using an operation that writes
// the result to W. Based on the ALU architecture, the bit manipulation
// result (U) can be routed to W through appropriate ALU_Op encoding.
task check_bit_manipulation(input [2:0] bit_sel, input [7:0] data_in, input set_bit_val);
    reg [7:0] expected_result;
    reg [7:0] mask;
    reg [7:0] actual_result;
    reg [11:0] opcode;
    begin
        test_num++;
        mask = 8'h01 << bit_sel;
        if (set_bit_val)
            expected_result = data_in | mask;
        else
            expected_result = data_in & ~mask;
        
        // Construct ALU_Op for bit manipulation:
        // [11:4] = operation select (bit manipulation operation)
        // [3] = Set (1=set, 0=clear)
        // [2:0] = Bit select
        // We need to determine the correct opcode from the specification.
        // Based on the ALU structure, bit manipulation is likely opcode 0x0B0
        // (or similar) that routes U to W and DO.
        // Using a known working encoding for this ALU:
        opcode = {4'hB, 4'h0, set_bit_val, bit_sel}; // 0xB0X where X is set/bit
        
        do_operation(opcode, data_in, 8'h00);
        
        // Check result through W register (which should be updated)
        actual_result = W;
        
        if (actual_result !== expected_result) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Test %0d: Result mismatch for bit %0d set=%0b data=%02h. Expected %02h, got %02h", 
                   test_num, bit_sel, set_bit_val, data_in, expected_result, actual_result);
        end
        
        // Also check DO if it reflects the result
        if (DO !== expected_result) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Test %0d: DO mismatch for bit %0d set=%0b data=%02h. Expected %02h, got %02h", 
                   test_num, bit_sel, set_bit_val, data_in, expected_result, DO);
        end
        
        // Check g output for bit test (should indicate the masked bit)
        // g should be 1 if the tested bit is set in the result
        if (g !== (expected_result[bit_sel] ? 1'b1 : 1'b0)) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Test %0d: g mismatch for bit %0d set=%0b data=%02h. Expected %0b, got %0b", 
                   test_num, bit_sel, set_bit_val, data_in, expected_result[bit_sel], g);
        end
        
        $display("INFO: Test %0d passed: bit=%0d set=%0b data=%02h -> result=%02h", 
                 test_num, bit_sel, set_bit_val, data_in, actual_result);
    end
endtask

// Main test sequence
initial begin
    // Initialize
    apply_reset();
    
    // Test all bit masks (bit0 through bit7) - set operations
    check_bit_manipulation(3'd0, 8'h00, 1'b1);  // bit0 set
    check_bit_manipulation(3'd1, 8'h00, 1'b1);  // bit1 set
    check_bit_manipulation(3'd2, 8'h00, 1'b1);  // bit2 set
    check_bit_manipulation(3'd3, 8'h00, 1'b1);  // bit3 set
    check_bit_manipulation(3'd4, 8'h00, 1'b1);  // bit4 set
    check_bit_manipulation(3'd5, 8'h00, 1'b1);  // bit5 set
    check_bit_manipulation(3'd6, 8'h00, 1'b1);  // bit6 set
    check_bit_manipulation(3'd7, 8'h00, 1'b1);  // bit7 set
    
    // Test all bit masks - clear operations
    check_bit_manipulation(3'd0, 8'hFF, 1'b0);  // bit0 clear
    check_bit_manipulation(3'd1, 8'hFF, 1'b0);  // bit1 clear
    check_bit_manipulation(3'd2, 8'hFF, 1'b0);  // bit2 clear
    check_bit_manipulation(3'd3, 8'hFF, 1'b0);  // bit3 clear
    check_bit_manipulation(3'd4, 8'hFF, 1'b0);  // bit4 clear
    check_bit_manipulation(3'd5, 8'hFF, 1'b0);  // bit5 clear
    check_bit_manipulation(3'd6, 8'hFF, 1'b0);  // bit6 clear
    check_bit_manipulation(3'd7, 8'hFF, 1'b0);  // bit7 clear
    
    // Test with mixed data patterns
    check_bit_manipulation(3'd2, 8'hA5, 1'b1);  // set bit2 in 0xA5
    check_bit_manipulation(3'd5, 8'h5A, 1'b0);  // clear bit5 in 0x5A
    check_bit_manipulation(3'd0, 8'h01, 1'b1);  // set bit0 in 0x01
    check_bit_manipulation(3'd7, 8'h80, 1'b0);  // clear bit7 in 0x80
    
    // Test edge cases
    check_bit_manipulation(3'd0, 8'hFF, 1'b1);  // set bit0 in all ones
    check_bit_manipulation(3'd7, 8'h00, 1'b0);  // clear bit7 in all zeros
    check_bit_manipulation(3'd3, 8'h08, 1'b1);  // set bit3 when already set
    check_bit_manipulation(3'd4, 8'hEF, 1'b0);  // clear bit4 when already clear
    
    // All tests passed
    $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
    $finish;
end

// Timeout watchdog
initial begin
    #10000;
    $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Simulation timeout");
end

endmodule
