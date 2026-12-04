`timescale 1ns/1ps

module tb_REQ_ALU_OUTPUT_SELECTION;
    // DUT signals
    reg Rst, Clk, CE, WE_PSW;
    reg [11:0] ALU_Op;
    reg [7:0] DI, KI;
    wire [7:0] DO;
    wire Z_Tst, g;
    wire [7:0] W;
    wire Z, DC, C;
    
    // Testbench control
    integer errors = 0;
    
    // Instantiate DUT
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
        end
    endtask
    
    // Task to apply one clock cycle with given inputs
    task apply_cycle(input [11:0] op, input [7:0] di, input [7:0] ki, input ce, input we_psw);
        begin
            @(negedge Clk);
            ALU_Op = op;
            DI = di;
            KI = ki;
            CE = ce;
            WE_PSW = we_psw;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check DO value
    task check_DO(input [7:0] expected, input string test_name);
        begin
            if (DO !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] %s - DO mismatch: expected %02h, got %02h", test_name, expected, DO);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        Rst = 0;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        
        // Test 1: reset_active
        apply_reset();
        check_DO(8'h00, "reset_active");
        $display("PASS: reset_active");
        
        // Test 2: output_addition (D_Sel = 2'b00, ALU_Op[7:6] = 00)
        // Addition: A = DI, B = W, no carry in
        // Set W to known value first
        apply_cycle(12'h000, 8'h00, 8'h00, 1, 0); // Initialize
        apply_cycle(12'h000, 8'h05, 8'h00, 1, 0); // W = 5 (through some operation)
        // Now test addition: DI + W = 0x0A + 0x05 = 0x0F
        apply_cycle(12'h000, 8'h0A, 8'h00, 1, 0);
        check_DO(8'h0F, "output_addition");
        $display("PASS: output_addition");
        
        // Test 3: output_logical (D_Sel = 2'b01, ALU_Op[7:6] = 01)
        // Logical AND: DI & W
        // Set W = 0x0F
        apply_cycle(12'h000, 8'h0F, 8'h00, 1, 0);
        // AND operation: DI=0x0A, W=0x0F => 0x0A
        apply_cycle(12'h040, 8'h0A, 8'h00, 1, 0);
        check_DO(8'h0A, "output_logical");
        $display("PASS: output_logical");
        
        // Test 4: output_shift (D_Sel = 2'b10, ALU_Op[7:6] = 10)
        // Shift left: W << 1
        // Set W = 0x01
        apply_cycle(12'h000, 8'h01, 8'h00, 1, 0);
        // Shift left operation
        apply_cycle(12'h080, 8'h00, 8'h00, 1, 0);
        check_DO(8'h02, "output_shift");
        $display("PASS: output_shift");
        
        // Test 5: output_bit_manip (D_Sel = 2'b11, ALU_Op[7:6] = 11)
        // Bit set: set bit 3 of DI
        apply_cycle(12'h0C0, 8'h00, 8'h00, 1, 0);
        check_DO(8'h08, "output_bit_manip");
        $display("PASS: output_bit_manip");
        
        // Additional corner cases
        // Test addition with carry
        apply_cycle(12'h000, 8'hFF, 8'h00, 1, 0); // W = 0xFF
        apply_cycle(12'h000, 8'h01, 8'h00, 1, 0); // 0xFF + 0x01 = 0x00 with carry
        check_DO(8'h00, "addition_carry_out");
        $display("PASS: addition_carry_out");
        
        // Test logical OR
        apply_cycle(12'h000, 8'hF0, 8'h00, 1, 0); // W = 0xF0
        apply_cycle(12'h040, 8'h0F, 8'h00, 1, 0); // OR: 0xF0 | 0x0F = 0xFF
        check_DO(8'hFF, "logical_or");
        $display("PASS: logical_or");
        
        // Test shift right
        apply_cycle(12'h000, 8'h80, 8'h00, 1, 0); // W = 0x80
        apply_cycle(12'h080, 8'h00, 8'h00, 1, 0); // Shift right
        check_DO(8'h40, "shift_right");
        $display("PASS: shift_right");
        
        // Test bit clear
        apply_cycle(12'h0C0, 8'hFF, 8'h00, 1, 0); // Clear bit 0
        check_DO(8'hFE, "bit_clear");
        $display("PASS: bit_clear");
        
        // Test CE disabled - DO should not change
        apply_cycle(12'h000, 8'h00, 8'h00, 0, 0); // CE=0
        check_DO(8'hFE, "ce_disabled");
        $display("PASS: ce_disabled");
        
        // Test reset during operation
        apply_cycle(12'h000, 8'h55, 8'h00, 1, 0);
        Rst = 1;
        @(posedge Clk);
        #1;
        check_DO(8'h00, "reset_during_op");
        Rst = 0;
        $display("PASS: reset_during_op");
        
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Testbench timeout");
    end

endmodule
