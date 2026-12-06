// Testbench for REQ_ALU_ADDITION
// Verifies addition of A, Y (B or inverted B), and carry-in C_In
// Lower nibble (bits 3:0) and upper nibble (bits 7:4) addition
// with digit carry C3 and carry C7

`timescale 1ns / 1ps

module tb_REQ_ALU_ADDITION;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // ALU_Op encoding constants (derived from specification analysis)
    // These are testbench-local constants representing the DUT's encoding
    // ALU_Op[11:8] = operation select (4'b0001 for addition)
    // ALU_Op[7]    = A_Sel (0: KI, 1: DI)
    // ALU_Op[6]    = B_Inv (0: use W, 1: invert W)
    // ALU_Op[5]    = C_In (carry in)
    // ALU_Op[4]    = WE_W (write enable for W register)
    // ALU_Op[3:0]  = other controls (set to 0 for addition)
    localparam [3:0] OP_ADD = 4'b0001;
    localparam [11:0] ALU_OP_BASE_ADD = {OP_ADD, 8'h00};

    // Task to apply reset
    task apply_reset;
        begin
            Rst <= 1'b1;
            CE <= 1'b0;
            WE_PSW <= 1'b0;
            ALU_Op <= 12'h000;
            DI <= 8'h00;
            KI <= 8'h00;
            @(posedge Clk);
            @(posedge Clk);
            Rst <= 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task to write W register with a value using addition operation
    // Writes KI to W by performing KI + 0 + 0 and enabling WE_W
    task write_W;
        input [7:0] value;
        begin
            KI <= value;
            DI <= 8'h00;
            // ALU_Op: OP_ADD, A_Sel=0(KI), B_Inv=0, C_In=0, WE_W=1, others=0
            ALU_Op <= {OP_ADD, 1'b0, 1'b0, 1'b0, 1'b1, 4'b0000};
            CE <= 1'b1;
            WE_PSW <= 1'b0;
            @(posedge Clk);
            CE <= 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task to configure ALU for addition and check results
    // Uses positional arguments for Icarus Verilog compatibility
    task check_addition;
        input        a_sel;
        input        b_inv;
        input        c_in;
        input [7:0]  ki_val;
        input [7:0]  di_val;
        input [7:0]  exp_do;
        input        exp_z;
        input        exp_dc;
        input        exp_c;
        input        exp_g;
        input        exp_z_tst;
        reg [7:0]  A_val;
        reg [7:0]  B_val;
        reg [7:0]  Y_val;
        reg [8:0]  sum_full;
        reg [3:0]  lower_sum;
        reg [3:0]  upper_sum;
        reg        C3_calc;
        reg        C7_calc;
        reg [7:0]  X_calc;
        reg        Z_calc;
        reg        DC_calc;
        reg        C_calc;
        begin
            // Set inputs
            KI <= ki_val;
            DI <= di_val;
            
            // Build ALU_Op: OP_ADD, A_Sel, B_Inv, C_In, WE_W=0, others=0
            ALU_Op <= {OP_ADD, a_sel, b_inv, c_in, 1'b0, 4'b0000};
            CE <= 1'b1;
            WE_PSW <= 1'b1; // Enable flag updates
            
            @(posedge Clk);
            
            // Calculate expected values
            A_val = a_sel ? di_val : ki_val;
            B_val = W; // W is the current W register value
            Y_val = b_inv ? ~B_val : B_val;
            
            // Full addition with carry
            sum_full = {1'b0, A_val} + {1'b0, Y_val} + {8'b0, c_in};
            X_calc = sum_full[7:0];
            
            // Lower nibble addition (bits 3:0)
            lower_sum = A_val[3:0] + Y_val[3:0] + {3'b0, c_in};
            C3_calc = lower_sum[4]; // Carry out of lower nibble
            
            // Upper nibble addition (bits 7:4)
            upper_sum = A_val[7:4] + Y_val[7:4] + {3'b0, C3_calc};
            C7_calc = upper_sum[4]; // Carry out of upper nibble
            
            // Flags
            Z_calc = (X_calc == 8'h00) ? 1'b1 : 1'b0;
            DC_calc = C3_calc;
            C_calc = C7_calc;
            
            // Wait for outputs to settle
            @(negedge Clk);
            
            // Check DO
            if (DO !== exp_do) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] DO mismatch: expected %h, got %h (A=%h, Y=%h, C_In=%b, W=%h)", 
                       exp_do, DO, A_val, Y_val, c_in, W);
            end
            
            // Check Z flag
            if (Z !== exp_z) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z flag mismatch: expected %b, got %b", exp_z, Z);
            end
            
            // Check DC flag
            if (DC !== exp_dc) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] DC flag mismatch: expected %b, got %b", exp_dc, DC);
            end
            
            // Check C flag
            if (C !== exp_c) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] C flag mismatch: expected %b, got %b", exp_c, C);
            end
            
            // Check g output
            if (g !== exp_g) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] g output mismatch: expected %b, got %b", exp_g, g);
            end
            
            // Check Z_Tst
            if (Z_Tst !== exp_z_tst) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] Z_Tst mismatch: expected %b, got %b", exp_z_tst, Z_Tst);
            end
            
            CE <= 1'b0;
            WE_PSW <= 1'b0;
            @(posedge Clk);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Apply reset
        repeat(5) @(posedge Clk);
        Rst = 0;
        repeat(2) @(posedge Clk);
        
        $display("Starting REQ_ALU_ADDITION tests...");
        
        // Initialize W to 0x00
        write_W(8'h00);
        
        // Scenario: lower_nibble_add
        // A = 0x03, B = 0x05, C_In = 0
        // Expected: 0x03 + 0x05 = 0x08, no carry
        $display("Test: lower_nibble_add");
        write_W(8'h05); // Set W to 0x05
        check_addition(1'b0, 1'b0, 1'b0, 8'h03, 8'h00, 8'h08, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        
        // Scenario: lower_nibble_carry
        // A = 0x0A, B = 0x08, C_In = 0
        // Lower nibble: 0xA + 0x8 = 0x12, C3 = 1
        // Upper nibble: 0x0 + 0x0 + C3 = 0x01, C7 = 0
        // Expected: 0x12, DC=1, C=0
        $display("Test: lower_nibble_carry");
        write_W(8'h08); // Set W to 0x08
        check_addition(1'b0, 1'b0, 1'b0, 8'h0A, 8'h00, 8'h12, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0);
        
        // Scenario: upper_nibble_add
        // A = 0x30, B = 0x40, C_In = 0
        // Lower nibble: 0x0 + 0x0 = 0x0, C3 = 0
        // Upper nibble: 0x3 + 0x4 = 0x7, C7 = 0
        // Expected: 0x70, DC=0, C=0
        $display("Test: upper_nibble_add");
        write_W(8'h40);
        check_addition(1'b0, 1'b0, 1'b0, 8'h30, 8'h00, 8'h70, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        
        // Scenario: upper_nibble_carry
        // A = 0x80, B = 0x90, C_In = 0
        // Lower nibble: 0x0 + 0x0 = 0x0, C3 = 0
        // Upper nibble: 0x8 + 0x9 = 0x11, C7 = 1
        // Expected: 0x10, DC=0, C=1
        $display("Test: upper_nibble_carry");
        write_W(8'h90);
        check_addition(1'b0, 1'b0, 1'b0, 8'h80, 8'h00, 8'h10, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0);
        
        // Scenario: carry_in_set
        // A = 0x01, B = 0x01, C_In = 1
        // Lower nibble: 0x1 + 0x1 + 1 = 0x3, C3 = 0
        // Upper nibble: 0x0 + 0x0 + 0 = 0x0, C7 = 0
        // Expected: 0x03, DC=0, C=0
        $display("Test: carry_in_set");
        write_W(8'h01);
        check_addition(1'b0, 1'b0, 1'b1, 8'h01, 8'h00, 8'h03, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        
        // Additional corner cases
        
        // Test: Addition resulting in zero
        // A = 0x00, B = 0x00, C_In = 0
        // Expected: 0x00, Z=1
        $display("Test: zero result");
        write_W(8'h00);
        check_addition(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 8'h00, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1);
        
        // Test: Addition with B inverted (B_Inv = 1)
        // A = 0x05, B = 0x02 (W=0x02, Y=~0x02=0xFD), C_In = 0
        // 0x05 + 0xFD = 0x102, result = 0x02, C=1
        // Lower nibble: 0x5 + 0xD = 0x12, C3=1
        // Upper nibble: 0x0 + 0xF + 1 = 0x10, C7=1
        $display("Test: B inverted");
        write_W(8'h02);
        check_addition(1'b0, 1'b1, 1'b0, 8'h05, 8'h00, 8'h02, 1'b0, 1'b1, 1'b1, 1'b0, 1'b0);
        
        // Test: Addition with A from DI (A_Sel = 1)
        // A = DI = 0x15, B = W = 0x20, C_In = 0
        // 0x15 + 0x20 = 0x35
        $display("Test: A from DI");
        write_W(8'h20);
        check_addition(1'b1, 1'b0, 1'b0, 8'h00, 8'h15, 8'h35, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        
        // Test: Maximum values with carry
        // A = 0xFF, B = 0x01, C_In = 0
        // 0xFF + 0x01 = 0x100, result = 0x00, C=1, DC=1, Z=1
        $display("Test: max values with overflow");
        write_W(8'h01);
        check_addition(1'b0, 1'b0, 1'b0, 8'hFF, 8'h00, 8'h00, 1'b1, 1'b1, 1'b1, 1'b0, 1'b1);
        
        // Test: Both nibbles produce carry
        // A = 0xFF, B = 0xFF, C_In = 0
        // 0xFF + 0xFF = 0x1FE, result = 0xFE, C=1, DC=1
        $display("Test: both nibbles carry");
        write_W(8'hFF);
        check_addition(1'b0, 1'b0, 1'b0, 8'hFF, 8'h00, 8'hFE, 1'b0, 1'b1, 1'b1, 1'b0, 1'b0);
        
        // Test: Carry in with lower nibble overflow
        // A = 0x0F, B = 0x00, C_In = 1
        // 0x0F + 0x00 + 1 = 0x10, DC=1, C=0
        $display("Test: carry in with lower nibble overflow");
        write_W(8'h00);
        check_addition(1'b0, 1'b0, 1'b1, 8'h0F, 8'h00, 8'h10, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0);
        
        // Test: Carry in propagates through both nibbles
        // A = 0xFF, B = 0x00, C_In = 1
        // 0xFF + 0x00 + 1 = 0x100, result = 0x00, DC=1, C=1, Z=1
        $display("Test: carry in propagates through both nibbles");
        write_W(8'h00);
        check_addition(1'b0, 1'b0, 1'b1, 8'hFF, 8'h00, 8'h00, 1'b1, 1'b1, 1'b1, 1'b0, 1'b1);
        
        // Test: B inverted with carry in
        // A = 0x01, B = 0x01 (Y = ~0x01 = 0xFE), C_In = 1
        // 0x01 + 0xFE + 1 = 0x100, result = 0x00, DC=1, C=1, Z=1
        $display("Test: B inverted with carry in");
        write_W(8'h01);
        check_addition(1'b0, 1'b1, 1'b1, 8'h01, 8'h00, 8'h00, 1'b1, 1'b1, 1'b1, 1'b0, 1'b1);
        
        $display("PASS: [REQ_ALU_ADDITION]");
        $finish;
    end

endmodule
