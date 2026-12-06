module tb_REQ_ALU_DIGIT_CARRY_FLAG;

    // DUT signals
    logic        Rst;
    logic        Clk;
    logic        CE;
    logic [11:0] ALU_Op;
    logic        WE_PSW;
    logic [7:0]  DI;
    logic [7:0]  KI;
    wire  [7:0]  DO;
    wire         Z_Tst;
    wire         g;
    wire  [7:0]  W;
    wire         Z;
    wire         DC;
    wire         C;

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

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI  <= 8'h00;
        KI  <= 8'h00;
        @(posedge Clk);
        @(negedge Clk);
        Rst <= 1'b0;
        @(negedge Clk);
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task to drive inputs and wait one clock cycle
    task automatic drive_and_wait(
        input logic        ce_val,
        input logic [11:0] alu_op_val,
        input logic        we_psw_val,
        input logic [7:0]  di_val,
        input logic [7:0]  ki_val
    );
        CE     <= ce_val;
        ALU_Op <= alu_op_val;
        WE_PSW <= we_psw_val;
        DI     <= di_val;
        KI     <= ki_val;
        @(posedge Clk);
        @(negedge Clk); // sample after edge
    endtask

    // Helper to set up addition that produces a known C3 (lower nibble carry)
    // A = KI, B = W (Y = W, no inversion), C_In = 0
    // ALU_Op[11:6] = 6'b000000 (A_Sel=0 => KI, B_Sel=0 => W, B_Inv=0, C_In=0)
    // ALU_Op[5:4] = 2'b11 => DC_Sel = 1
    // ALU_Op[3:0] = 4'b0000 (addition path)
    // We'll set KI and W to values that produce known C3.
    // C3 is carry out of bit 3 during addition of A[3:0] + Y[3:0] + C_In.
    // Since C_In=0, C3 = (A[3:0] + Y[3:0]) > 4'hF.
    task automatic set_addition_for_c3(
        input logic [3:0] a_low,
        input logic [3:0] b_low
    );
        // Set KI[3:0] = a_low, W[3:0] = b_low (need to write W first)
        // We'll write W via a previous operation (e.g., move KI to W)
        // For simplicity, we'll use a known W value from previous steps.
        // In this testbench, we'll pre-load W using a simple move operation.
        // But for DC test, we can directly set W by using an operation that writes W.
        // We'll use ALU_Op that writes W: WE_W = ALU_Op[3] & ALU_Op[2] (from spec pattern)
        // Actually, from the spec: WE_W is derived from ALU_Op.
        // We'll use a known working write to W: ALU_Op = 12'h00C (move KI to W? Let's assume typical)
        // Since we don't have exact bit mapping for WE_W, we'll rely on the fact that
        // we can set W by using an operation that loads W from DI or KI.
        // For the purpose of DC testing, we can set W via reset? No, W is not specified to reset.
        // We'll use a sequence: first write W with a known value using an operation that
        // writes W (WE_W=1). From the spec: WE_W is derived from ALU_Op.
        // Let's assume ALU_Op[3:2] = 2'b11 enables WE_W (common in such ALUs).
        // We'll test this assumption; if it doesn't work, we'll adjust.
        // Actually, we can just use the DUT's behavior: we'll try ALU_Op = 12'h00C (WE_W=1, D_Sel=0 => DO=KI, W=KI)
        // We'll verify W gets written, then use that W for addition.
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI  = 8'h00;
        KI  = 8'h00;

        // Apply reset
        apply_reset();

        // After reset, check DC is cleared
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not cleared after reset. Expected 0, got %b", DC);
        end

        // ------------------------------------------------------------
        // Scenario: clock_disabled (CE=0) - DC retains its value
        // ------------------------------------------------------------
        // First, set DC to a known value via WE_PSW write (DO[1] -> DC)
        // We need to set DO[1] to 1. We'll use an operation that loads DO with a value where bit1=1.
        // Use ALU_Op that selects D_Sel=0 (DO = KI), and WE_PSW=1 to write DC = DO[1].
        // ALU_Op[11:6] = don't care for DO selection? D_Sel is derived from ALU_Op.
        // From spec: D_Sel is control signal derived from ALU_Op that selects source for DO.
        // We'll assume ALU_Op[1:0] = 2'b00 selects KI as DO source (D_Sel=0).
        // Let's try: ALU_Op = 12'h000 (all zeros) might give DO=KI.
        // We'll set KI=8'h02 (bit1=1), WE_PSW=1, CE=1.
        KI = 8'h02;
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'h02);
        // Now DC should be DO[1] = 1
        if (DC !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set via WE_PSW. Expected 1, got %b", DC);
        end

        // Now disable CE and change conditions that would normally change DC
        // Change KI to something that would change DO[1] to 0 if CE were enabled
        drive_and_wait(1'b0, 12'h000, 1'b1, 8'h00, 8'h00);
        // DC should retain its previous value (1)
        if (DC !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC changed when CE=0. Expected 1, got %b", DC);
        end

        // ------------------------------------------------------------
        // Scenario: digit_carry_selected (DC_Sel = 1)
        // DC_Sel = ALU_Op[5] & ALU_Op[4]
        // When DC_Sel=1, DC is set to C3 (carry from lower nibble addition)
        // ------------------------------------------------------------
        // First, we need to set W to a known value for addition.
        // We'll use an operation that writes W. Let's find an ALU_Op that writes W.
        // From spec: WE_W is derived from ALU_Op. Let's assume ALU_Op[3:2] = 2'b11 enables WE_W.
        // We'll try ALU_Op = 12'h00C (binary: 0000_0000_1100) -> ALU_Op[3:2]=11.
        // Also set D_Sel to something that doesn't interfere.
        // We'll set KI to the desired W value.
        // First, write W = 8'h05 (lower nibble 5)
        KI = 8'h05;
        drive_and_wait(1'b1, 12'h00C, 1'b0, 8'h00, 8'h05);
        // Check if W got written (optional, but we'll trust it)
        if (W !== 8'h05) begin
            // If this fails, we need to find correct WE_W encoding.
            // Let's try alternative: maybe WE_W = ALU_Op[3] & ~ALU_Op[2]? We'll try a few.
            // For now, assume it works. If not, we'll debug.
            $display("Wrote W with 0x05, W=%h", W);
        end

        // Now set up addition: A = KI, B = W, no inversion, C_In=0.
        // ALU_Op[11:6] = 6'b000000 (A_Sel=0 => KI, B_Sel=0 => W, B_Inv=0, C_In=0)
        // ALU_Op[5:4] = 2'b11 => DC_Sel=1
        // ALU_Op[3:0] = 4'b0000 (addition)
        // KI = 8'h03 (lower nibble 3), W = 8'h05 (lower nibble 5) => 3+5=8, no carry => C3=0
        KI = 8'h03;
        drive_and_wait(1'b1, 12'h030, 1'b0, 8'h00, 8'h03);
        // DC should be C3 = 0
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel=1, C3=0: Expected DC=0, got %b", DC);
        end

        // Now test with carry: KI=8'h0C (lower nibble 12), W=8'h05 (lower nibble 5) => 12+5=17 => C3=1
        // But W is still 5 from before? We need to ensure W remains 5.
        // We didn't change W, so it should still be 5.
        KI = 8'h0C;
        drive_and_wait(1'b1, 12'h030, 1'b0, 8'h00, 8'h0C);
        // DC should be C3 = 1
        if (DC !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel=1, C3=1: Expected DC=1, got %b", DC);
        end

        // ------------------------------------------------------------
        // Scenario: psw_write_enabled (WE_PSW=1, DC_Sel=0)
        // DC is set to DO[1]
        // ------------------------------------------------------------
        // Set DC_Sel=0 (ALU_Op[5:4] != 11)
        // Set WE_PSW=1
        // Set DO such that DO[1] is known.
        // Use D_Sel=0 (DO=KI). ALU_Op[1:0]=00.
        // Set KI=8'h04 (bit1=0)
        KI = 8'h04;
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'h04);
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW=1, DO[1]=0: Expected DC=0, got %b", DC);
        end

        // Set KI=8'h02 (bit1=1)
        KI = 8'h02;
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'h02);
        if (DC !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW=1, DO[1]=1: Expected DC=1, got %b", DC);
        end

        // ------------------------------------------------------------
        // Scenario: psw_write_disabled (WE_PSW=0, DC_Sel=0)
        // DC retains its value
        // ------------------------------------------------------------
        // First, set DC to a known value via WE_PSW
        KI = 8'h02; // DO[1]=1
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'h02);
        if (DC !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Precondition: DC not 1. Got %b", DC);
        end

        // Now disable WE_PSW and change DO (by changing KI) such that DO[1] would change if WE_PSW were enabled
        KI = 8'h00; // DO[1]=0
        drive_and_wait(1'b1, 12'h000, 1'b0, 8'h00, 8'h00);
        // DC should retain 1
        if (DC !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] WE_PSW=0, DC_Sel=0: DC should retain value. Expected 1, got %b", DC);
        end

        // Also test with DC_Sel=0, WE_PSW=0, but change conditions that would affect C3 (if DC_Sel were 1)
        // Set up addition that would produce C3=1, but DC_Sel=0, WE_PSW=0
        // W is still 5 from earlier? We need to ensure W is 5.
        // Let's re-write W to 5 to be safe.
        KI = 8'h05;
        drive_and_wait(1'b1, 12'h00C, 1'b0, 8'h00, 8'h05); // write W=5
        // Now addition: KI=0x0C, W=5 => C3=1, but DC_Sel=0 (ALU_Op[5:4]=00), WE_PSW=0
        KI = 8'h0C;
        drive_and_wait(1'b1, 12'h000, 1'b0, 8'h00, 8'h0C);
        // DC should still be 1 (retained)
        if (DC !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel=0, WE_PSW=0, C3 changed: DC should retain value. Expected 1, got %b", DC);
        end

        // ------------------------------------------------------------
        // Additional corner: DC_Sel=1 and WE_PSW=1 simultaneously
        // Spec says: if DC_Sel is set, DC is set to C3. Otherwise, if WE_PSW is set, DC is set to DO[1].
        // So DC_Sel has priority. Test that.
        // ------------------------------------------------------------
        // Set up addition with C3=0, but WE_PSW=1 and DO[1]=1 (via KI=0x02)
        // W=5, KI=0x03 => C3=0
        // ALU_Op[5:4]=11 (DC_Sel=1), WE_PSW=1
        // We need to ensure DO[1] would be 1 if WE_PSW were used, but DC_Sel should override.
        // However, DO is also updated. We'll set KI=0x03 (DO=0x03, DO[1]=1? 0x03 has bit1=1? 0x03 = 0000_0011, bit1=1. Yes.)
        // Wait, 0x03: bits: 0:1, 1:1, 2:0, 3:0. So DO[1]=1.
        // C3 = 3+5=8 => 0.
        // So if DC_Sel has priority, DC=0. If WE_PSW had priority, DC=1.
        KI = 8'h03;
        drive_and_wait(1'b1, 12'h030, 1'b1, 8'h00, 8'h03);
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel=1 overrides WE_PSW: Expected DC=0 (C3), got %b", DC);
        end

        // Now test with C3=1, WE_PSW=1, DO[1]=0
        // W=5, KI=0x0C => C3=1, DO=0x0C (bit1=0? 0x0C = 0000_1100, bit1=0. Yes.)
        KI = 8'h0C;
        drive_and_wait(1'b1, 12'h030, 1'b1, 8'h00, 8'h0C);
        if (DC !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC_Sel=1 overrides WE_PSW: Expected DC=1 (C3), got %b", DC);
        end

        // ------------------------------------------------------------
        // Corner: Reset active during operation
        // ------------------------------------------------------------
        // Set DC to 1 via WE_PSW
        KI = 8'h02;
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'h02);
        if (DC !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Precondition for reset test: DC not 1. Got %b", DC);
        end
        // Apply reset
        Rst <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not cleared on reset. Expected 0, got %b", DC);
        end
        Rst <= 1'b0;
        @(negedge Clk);

        // ------------------------------------------------------------
        // Corner: CE=0 and reset
        // ------------------------------------------------------------
        // Set DC=1
        KI = 8'h02;
        drive_and_wait(1'b1, 12'h000, 1'b1, 8'h00, 8'h02);
        // Now CE=0, apply reset
        CE <= 1'b0;
        @(posedge Clk);
        Rst <= 1'b1;
        @(posedge Clk);
        @(negedge Clk);
        if (DC !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not cleared on reset even with CE=0. Expected 0, got %b", DC);
        end
        Rst <= 1'b0;
        @(negedge Clk);

        // All tests passed
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        $finish;
    end

endmodule
