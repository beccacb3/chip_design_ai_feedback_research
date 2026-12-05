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

// Clock generation
initial Clk = 0;
always #5 Clk = ~Clk;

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

// Task to perform bit manipulation operation
// Set = ALU_Op[3], Bit = ALU_Op[2:0]
task test_bit_manip(input logic set, input logic [2:0] bit_sel, input logic [7:0] di_value);
    begin
        logic [7:0] mask;
        logic [7:0] expected_U;
        logic expected_g;
        
        // Compute expected mask and result
        mask = 8'b00000001 << bit_sel;
        if (set)
            expected_U = di_value | mask;
        else
            expected_U = di_value & ~mask;
        
        // Set up ALU operation with proper setup time
        ALU_Op = {8'h00, set, bit_sel}; // ALU_Op[3] = set, ALU_Op[2:0] = bit_sel
        DI = di_value;
        CE = 1;
        WE_PSW = 0;
        
        // Wait for setup time before clock edge
        #1;
        @(posedge Clk);
        #1; // Sample after output settles
        
        // Check DO equals expected_U
        if (DO !== expected_U) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO mismatch for set=%0d bit=%0d DI=%02h: expected %02h, got %02h", 
                   set, bit_sel, di_value, expected_U, DO);
        end
        
        // Check g output (bit test result)
        expected_g = di_value[bit_sel];
        if (g !== expected_g) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] g mismatch for set=%0d bit=%0d DI=%02h: expected %0b, got %0b", 
                   set, bit_sel, di_value, expected_g, g);
        end
        
        // Check Z_Tst (zero test on DO)
        if (Z_Tst !== (expected_U == 8'h00)) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Z_Tst mismatch for set=%0d bit=%0d DI=%02h: expected %0b, got %0b", 
                   set, bit_sel, di_value, (expected_U == 8'h00), Z_Tst);
        end
        
        // Deassert CE after operation
        CE = 0;
        #1;
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    Rst = 0;
    CE = 0;
    WE_PSW = 0;
    ALU_Op = 12'h000;
    DI = 8'h00;
    KI = 8'h00;
    
    // Apply reset
    apply_reset();
    
    // Test all bit masks (set operation)
    // Test bit0_mask
    test_bit_manip(1, 3'd0, 8'h00);
    test_bit_manip(1, 3'd0, 8'hFF);
    test_bit_manip(1, 3'd0, 8'h55);
    
    // Test bit1_mask
    test_bit_manip(1, 3'd1, 8'h00);
    test_bit_manip(1, 3'd1, 8'hFF);
    test_bit_manip(1, 3'd1, 8'hAA);
    
    // Test bit2_mask
    test_bit_manip(1, 3'd2, 8'h00);
    test_bit_manip(1, 3'd2, 8'hFF);
    test_bit_manip(1, 3'd2, 8'h33);
    
    // Test bit3_mask
    test_bit_manip(1, 3'd3, 8'h00);
    test_bit_manip(1, 3'd3, 8'hFF);
    test_bit_manip(1, 3'd3, 8'h0F);
    
    // Test bit4_mask
    test_bit_manip(1, 3'd4, 8'h00);
    test_bit_manip(1, 3'd4, 8'hFF);
    test_bit_manip(1, 3'd4, 8'hF0);
    
    // Test bit5_mask
    test_bit_manip(1, 3'd5, 8'h00);
    test_bit_manip(1, 3'd5, 8'hFF);
    test_bit_manip(1, 3'd5, 8'h0F);
    
    // Test bit6_mask
    test_bit_manip(1, 3'd6, 8'h00);
    test_bit_manip(1, 3'd6, 8'hFF);
    test_bit_manip(1, 3'd6, 8'hAA);
    
    // Test bit7_mask
    test_bit_manip(1, 3'd7, 8'h00);
    test_bit_manip(1, 3'd7, 8'hFF);
    test_bit_manip(1, 3'd7, 8'h55);
    
    // Test clear operation (set = 0)
    // Test bit0_mask clear
    test_bit_manip(0, 3'd0, 8'h00);
    test_bit_manip(0, 3'd0, 8'hFF);
    test_bit_manip(0, 3'd0, 8'h55);
    
    // Test bit1_mask clear
    test_bit_manip(0, 3'd1, 8'h00);
    test_bit_manip(0, 3'd1, 8'hFF);
    test_bit_manip(0, 3'd1, 8'hAA);
    
    // Test bit2_mask clear
    test_bit_manip(0, 3'd2, 8'h00);
    test_bit_manip(0, 3'd2, 8'hFF);
    test_bit_manip(0, 3'd2, 8'h33);
    
    // Test bit3_mask clear
    test_bit_manip(0, 3'd3, 8'h00);
    test_bit_manip(0, 3'd3, 8'hFF);
    test_bit_manip(0, 3'd3, 8'h0F);
    
    // Test bit4_mask clear
    test_bit_manip(0, 3'd4, 8'h00);
    test_bit_manip(0, 3'd4, 8'hFF);
    test_bit_manip(0, 3'd4, 8'hF0);
    
    // Test bit5_mask clear
    test_bit_manip(0, 3'd5, 8'h00);
    test_bit_manip(0, 3'd5, 8'hFF);
    test_bit_manip(0, 3'd5, 8'h0F);
    
    // Test bit6_mask clear
    test_bit_manip(0, 3'd6, 8'h00);
    test_bit_manip(0, 3'd6, 8'hFF);
    test_bit_manip(0, 3'd6, 8'hAA);
    
    // Test bit7_mask clear
    test_bit_manip(0, 3'd7, 8'h00);
    test_bit_manip(0, 3'd7, 8'hFF);
    test_bit_manip(0, 3'd7, 8'h55);
    
    // Additional edge cases
    // Test with all bits set
    test_bit_manip(1, 3'd0, 8'hFF);
    test_bit_manip(0, 3'd0, 8'hFF);
    
    // Test with alternating patterns
    test_bit_manip(1, 3'd1, 8'hAA);
    test_bit_manip(0, 3'd1, 8'hAA);
    
    // Test with random patterns
    test_bit_manip(1, 3'd5, 8'h3C);
    test_bit_manip(0, 3'd5, 8'h3C);
    
    // Disable CE and verify no change
    CE = 0;
    ALU_Op = {8'h00, 1'b1, 3'd0};
    DI = 8'h00;
    #1;
    @(posedge Clk);
    #1;
    if (DO !== 8'h00) begin
        $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO changed when CE=0");
    end
    
    $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
    $finish;
end

endmodule
