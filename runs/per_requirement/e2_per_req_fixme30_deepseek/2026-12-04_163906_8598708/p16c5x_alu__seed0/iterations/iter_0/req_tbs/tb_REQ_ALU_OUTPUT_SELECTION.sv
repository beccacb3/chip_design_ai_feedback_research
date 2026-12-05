module tb_REQ_ALU_OUTPUT_SELECTION;
    // DUT signals
    logic Rst, Clk, CE, WE_PSW;
    logic [11:0] ALU_Op;
    logic [7:0] DI, KI;
    logic [7:0] DO;
    logic Z_Tst, g;
    logic [7:0] W;
    logic Z, DC, C;
    
    // Testbench control
    integer errors = 0;
    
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
        Rst = 1;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to apply one operation and sample output
    task apply_op(input [11:0] op, input [7:0] di, input [7:0] ki, input ce, input we_psw);
        ALU_Op = op;
        DI = di;
        KI = ki;
        CE = ce;
        WE_PSW = we_psw;
        @(posedge Clk);
        #1; // Sample after clock edge
    endtask
    
    // Task to check DO value
    task check_DO(input [7:0] expected, input string scenario);
        if (DO !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s: DO = %02h, expected %02h", scenario, DO, expected);
        end
    endtask
    
    // Task to check reset condition
    task check_reset();
        Rst = 1;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        @(posedge Clk);
        #1;
        check_DO(8'h00, "reset_active");
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        ALU_Op = 12'h000;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        
        // Test 1: Reset active
        check_reset();
        
        // Test 2: Output addition (D_Sel = 2'b00, ALU_Op[7:6] = 00)
        // Addition: A = DI, B = W, Y = B, X = A + Y + C_In
        // Set W to known value first
        apply_op(12'b00_0000_0000, 8'h00, 8'h00, 1, 0); // Initialize W
        // Now test addition: DI=0x05, W=0x03, expect DO=0x08
        apply_op(12'b00_0000_0000, 8'h05, 8'h00, 1, 0);
        check_DO(8'h08, "output_addition");
        
        // Test 3: Output logical (D_Sel = 2'b01, ALU_Op[7:6] = 01)
        // Logical AND: DI & W
        apply_op(12'b01_0000_0000, 8'h0F, 8'h00, 1, 0);
        check_DO(8'h0F & 8'h08, "output_logical");
        
        // Test 4: Output shift (D_Sel = 2'b10, ALU_Op[7:6] = 10)
        // Shift left: S = W << 1
        apply_op(12'b10_0000_0000, 8'h00, 8'h00, 1, 0);
        check_DO(8'h10, "output_shift");
        
        // Test 5: Output bit manipulation (D_Sel = 2'b11, ALU_Op[7:6] = 11)
        // Bit set: U = DI | Msk, where Msk = 1 << Bit
        // Set Bit = 2 (ALU_Op[2:0] = 010), DI = 0x00, expect DO = 0x04
        apply_op(12'b11_0000_0010, 8'h00, 8'h00, 1, 0);
        check_DO(8'h04, "output_bit_manip");
        
        // Additional edge cases
        // Test addition with carry
        apply_op(12'b00_0000_0000, 8'hFF, 8'h00, 1, 0);
        check_DO(8'h07, "output_addition_carry");
        
        // Test logical OR
        apply_op(12'b01_0000_0001, 8'hF0, 8'h00, 1, 0);
        check_DO(8'hF7, "output_logical_or");
        
        // Test shift right
        apply_op(12'b10_0000_0001, 8'h00, 8'h00, 1, 0);
        check_DO(8'h03, "output_shift_right");
        
        // Test bit clear
        apply_op(12'b11_0000_0010, 8'hFF, 8'h00, 1, 0);
        check_DO(8'hFB, "output_bit_clear");
        
        // Test CE disabled - DO should hold previous value
        apply_op(12'b00_0000_0000, 8'hAA, 8'h00, 0, 0);
        check_DO(8'hFB, "output_ce_disabled");
        
        // Test WE_PSW disabled - flags not updated but DO still updates
        apply_op(12'b00_0000_0000, 8'h01, 8'h00, 1, 0);
        check_DO(8'hFC, "output_we_psw_disabled");
        
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        $finish;
    end
    
    // Monitor for unexpected X values
    always @(posedge Clk) begin
        if (Rst === 1'bx || Clk === 1'bx) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Unknown value on control signals");
        end
    end
    
endmodule
