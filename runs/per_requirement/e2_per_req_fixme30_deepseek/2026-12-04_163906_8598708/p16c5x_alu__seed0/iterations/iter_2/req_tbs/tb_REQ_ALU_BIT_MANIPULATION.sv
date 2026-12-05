`timescale 1ns/1ps

module tb_REQ_ALU_BIT_MANIPULATION;
    // DUT signals
    reg Rst, Clk, CE, WE_PSW;
    reg [11:0] ALU_Op;
    reg [7:0] DI, KI;
    wire [7:0] DO;
    wire Z_Tst, g;
    wire [7:0] W;
    wire Z, DC, C;
    
    // Testbench variables
    integer test_count = 0;
    reg [7:0] expected_DO;
    reg expected_g;
    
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
    task apply_reset;
        begin
            Rst = 1;
            CE = 0;
            WE_PSW = 0;
            ALU_Op = 12'h000;
            DI = 8'h00;
            KI = 8'h00;
            @(posedge Clk);
            #5;
            Rst = 0;
            @(posedge Clk);
            #5;
        end
    endtask
    
    // Task to perform bit manipulation operation
    // ALU_Op[2:0] = bit position
    // ALU_Op[3] = set/clear (1=set, 0=clear)
    // ALU_Op[11:4] = 0 for bit manipulation (based on spec)
    task do_bit_op;
        input [2:0] bit_pos;
        input set_clear; // 1=set, 0=clear
        input [7:0] data_in;
        reg [7:0] expected_DO_local;
        reg expected_g_local;
        begin
            // Setup ALU_Op for bit manipulation
            ALU_Op = {8'h00, set_clear, bit_pos};
            DI = data_in;
            CE = 1;
            WE_PSW = 1;
            @(posedge Clk);
            #5; // Wait for outputs to settle
            
            // Calculate expected results
            if (set_clear)
                expected_DO_local = data_in | (8'h01 << bit_pos);
            else
                expected_DO_local = data_in & ~(8'h01 << bit_pos);
            
            expected_g_local = (data_in >> bit_pos) & 1'b1;
            
            // Check outputs
            if (DO !== expected_DO_local) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO mismatch for bit %0d %s: expected %02h, got %02h", 
                       bit_pos, set_clear ? "set" : "clear", expected_DO_local, DO);
            end
            
            if (g !== expected_g_local) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] g mismatch for bit %0d: expected %0b, got %0b",
                       bit_pos, expected_g_local, g);
            end
            
            // Update expected values for subsequent checks
            expected_DO = expected_DO_local;
            expected_g = expected_g_local;
            test_count = test_count + 1;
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
        
        // Test all bit positions with set operation on zero data
        do_bit_op(3'd0, 1'b1, 8'h00); // bit0_mask, set_bit
        do_bit_op(3'd1, 1'b1, 8'h00); // bit1_mask, set_bit
        do_bit_op(3'd2, 1'b1, 8'h00); // bit2_mask, set_bit
        do_bit_op(3'd3, 1'b1, 8'h00); // bit3_mask, set_bit
        do_bit_op(3'd4, 1'b1, 8'h00); // bit4_mask, set_bit
        do_bit_op(3'd5, 1'b1, 8'h00); // bit5_mask, set_bit
        do_bit_op(3'd6, 1'b1, 8'h00); // bit6_mask, set_bit
        do_bit_op(3'd7, 1'b1, 8'h00); // bit7_mask, set_bit
        
        // Test all bit positions with clear operation on all-ones data
        do_bit_op(3'd0, 1'b0, 8'hFF); // bit0_mask, clear_bit
        do_bit_op(3'd1, 1'b0, 8'hFF); // bit1_mask, clear_bit
        do_bit_op(3'd2, 1'b0, 8'hFF); // bit2_mask, clear_bit
        do_bit_op(3'd3, 1'b0, 8'hFF); // bit3_mask, clear_bit
        do_bit_op(3'd4, 1'b0, 8'hFF); // bit4_mask, clear_bit
        do_bit_op(3'd5, 1'b0, 8'hFF); // bit5_mask, clear_bit
        do_bit_op(3'd6, 1'b0, 8'hFF); // bit6_mask, clear_bit
        do_bit_op(3'd7, 1'b0, 8'hFF); // bit7_mask, clear_bit
        
        // Test with mixed data patterns
        do_bit_op(3'd0, 1'b1, 8'h55); // set bit 0 on 0x55
        do_bit_op(3'd3, 1'b1, 8'hAA); // set bit 3 on 0xAA
        do_bit_op(3'd5, 1'b0, 8'hFF); // clear bit 5 on 0xFF
        do_bit_op(3'd7, 1'b0, 8'h80); // clear bit 7 on 0x80
        
        // Test edge cases
        do_bit_op(3'd0, 1'b1, 8'h01); // set already set bit
        do_bit_op(3'd7, 1'b0, 8'h00); // clear already clear bit
        do_bit_op(3'd4, 1'b1, 8'hF0); // set bit in high nibble
        do_bit_op(3'd2, 1'b0, 8'h0F); // clear bit in low nibble
        
        // Test with CE=0 - no update should occur
        CE = 0;
        ALU_Op = {8'h00, 1'b1, 3'd3};
        DI = 8'h00;
        @(posedge Clk);
        #5;
        // DO should not change from previous value
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO changed when CE=0: expected %02h, got %02h", expected_DO, DO);
        end
        
        // Test with WE_PSW=0 - DO should still update
        CE = 1;
        WE_PSW = 0;
        ALU_Op = {8'h00, 1'b1, 3'd1};
        DI = 8'h00;
        @(posedge Clk);
        #5;
        // DO should update to 0x02
        if (DO !== 8'h02) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO mismatch with WE_PSW=0: expected 02, got %02h", DO);
        end
        expected_DO = 8'h02;
        
        // Test reset behavior
        apply_reset();
        if (DO !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] DO not reset to 0: got %02h", DO);
        end
        
        // Verify all required scenarios were covered
        if (test_count < 24) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Not all scenarios tested: %0d tests performed", test_count);
        end
        
        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Simulation timeout");
    end

endmodule
