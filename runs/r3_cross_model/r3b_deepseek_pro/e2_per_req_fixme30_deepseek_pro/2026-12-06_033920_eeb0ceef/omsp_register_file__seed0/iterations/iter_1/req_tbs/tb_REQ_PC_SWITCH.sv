module tb_REQ_PC_SWITCH;

    // DUT interface signals
    logic               cpuoff;
    logic               gie;
    logic               oscoff;
    logic [15:0]        pc_sw;
    logic               pc_sw_wr;
    logic [15:0]        reg_dest;
    logic [15:0]        reg_src;
    logic               scg1;
    logic [3:0]         status;
    logic [3:0]         alu_stat;
    logic [3:0]         alu_stat_wr;
    logic               inst_bw;
    logic [15:0]        inst_dest;
    logic [15:0]        inst_src;
    logic               mclk;
    logic [15:0]        pc;
    logic               puc;
    logic [15:0]        reg_dest_val;
    logic               reg_dest_wr;
    logic               reg_pc_call;
    logic [15:0]        reg_sp_val;
    logic               reg_sp_wr;
    logic               reg_sr_wr;
    logic               reg_sr_clr;
    logic               reg_incr;

    // DUT instantiation
    omsp_register_file dut (
        .cpuoff         (cpuoff),
        .gie            (gie),
        .oscoff         (oscoff),
        .pc_sw          (pc_sw),
        .pc_sw_wr        (pc_sw_wr),
        .reg_dest       (reg_dest),
        .reg_src        (reg_src),
        .scg1           (scg1),
        .status         (status),
        .alu_stat       (alu_stat),
        .alu_stat_wr    (alu_stat_wr),
        .inst_bw        (inst_bw),
        .inst_dest      (inst_dest),
        .inst_src       (inst_src),
        .mclk           (mclk),
        .pc             (pc),
        .puc            (puc),
        .reg_dest_val   (reg_dest_val),
        .reg_dest_wr    (reg_dest_wr),
        .reg_pc_call    (reg_pc_call),
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    initial begin
        mclk = 1'b0;
        forever #5 mclk = ~mclk;
    end

    // Task to apply reset
    task automatic apply_reset();
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        @(posedge mclk);
    endtask

    // Task to initialize all inputs to inactive/default state
    task automatic init_inputs();
        alu_stat        = 4'b0;
        alu_stat_wr     = 4'b0;
        inst_bw         = 1'b0;
        inst_dest       = 16'b0;
        inst_src        = 16'b0;
        pc              = 16'h0000;
        reg_dest_val    = 16'h0000;
        reg_dest_wr     = 1'b0;
        reg_pc_call     = 1'b0;
        reg_sp_val      = 16'h0000;
        reg_sp_wr       = 1'b0;
        reg_sr_wr       = 1'b0;
        reg_sr_clr      = 1'b0;
        reg_incr        = 1'b0;
    endtask

    // Helper to wait for a number of clock cycles
    task automatic wait_cycles(int n);
        repeat (n) @(posedge mclk);
    endtask

    // Compute expected pc_sw value based on inst_bw and reg_dest_val
    // According to spec: reg_dest_val_in is modified for byte operations
    // by zeroing the upper 8 bits.
    function automatic logic [15:0] compute_expected_pc_sw(
        input logic bw,
        input logic [15:0] dest_val
    );
        if (bw)
            compute_expected_pc_sw = {8'h00, dest_val[7:0]};
        else
            compute_expected_pc_sw = dest_val;
    endfunction

    // Check pc_sw and pc_sw_wr against expected values
    // When pc_sw_wr is expected to be 1, also verify pc_sw value.
    // When pc_sw_wr is expected to be 0, only verify pc_sw_wr is 0
    // (spec does not define pc_sw value when pc_sw_wr is deasserted).
    task automatic check_pc_sw(
        input string scenario,
        input logic [15:0] expected_pc_sw,
        input logic        expected_pc_sw_wr
    );
        // Allow a small delta for combinational propagation
        #1;
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b",
                   scenario, expected_pc_sw_wr, pc_sw_wr);
        end
        // Only check pc_sw value when pc_sw_wr is expected to be asserted
        if (expected_pc_sw_wr === 1'b1) begin
            if (pc_sw !== expected_pc_sw) begin
                $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected 0x%04h, got 0x%04h",
                       scenario, expected_pc_sw, pc_sw);
            end
        end
    endtask

    // ============================================================
    // Test Scenarios
    // ============================================================

    initial begin
        init_inputs();
        apply_reset();

        // --------------------------------------------------------
        // Scenario: pc_write_active (word mode)
        // Description: When inst_dest selects r0 (PC) and reg_dest_wr is asserted,
        //              pc_sw should reflect reg_dest_val_in (word mode: no modification)
        //              and pc_sw_wr should be asserted.
        // --------------------------------------------------------
        begin
            string scenario = "pc_write_active_word";
            logic [15:0] expected_val;
            inst_bw = 1'b0;
            inst_dest = 16'h0001; // r0 (PC) is bit 0
            reg_dest_val = 16'hABCD;
            reg_dest_wr = 1'b1;
            reg_pc_call = 1'b0;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            check_pc_sw(scenario, expected_val, 1'b1);
            // De-assert
            reg_dest_wr = 1'b0;
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Scenario: pc_call_active (word mode)
        // Description: When reg_pc_call is asserted, pc_sw should reflect
        //              reg_dest_val_in and pc_sw_wr should be asserted,
        //              regardless of inst_dest.
        // --------------------------------------------------------
        begin
            string scenario = "pc_call_active_word";
            logic [15:0] expected_val;
            inst_bw = 1'b0;
            inst_dest = 16'h0000; // Not r0
            reg_dest_val = 16'h1234;
            reg_dest_wr = 1'b0;
            reg_pc_call = 1'b1;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            check_pc_sw(scenario, expected_val, 1'b1);
            reg_pc_call = 1'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Scenario: pc_write_byte_mode
        // Description: When inst_dest selects r0, reg_dest_wr is asserted,
        //              and inst_bw indicates byte operation (inst_bw=1),
        //              pc_sw should be {8'h00, reg_dest_val[7:0]}.
        // --------------------------------------------------------
        begin
            string scenario = "pc_write_byte_mode";
            logic [15:0] expected_val;
            inst_bw = 1'b1; // Byte mode
            inst_dest = 16'h0001; // r0
            reg_dest_val = 16'hABCD;
            reg_dest_wr = 1'b1;
            reg_pc_call = 1'b0;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            check_pc_sw(scenario, expected_val, 1'b1);
            reg_dest_wr = 1'b0;
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Scenario: pc_write_word_mode (explicit)
        // --------------------------------------------------------
        begin
            string scenario = "pc_write_word_mode_explicit";
            logic [15:0] expected_val;
            inst_bw = 1'b0; // Word mode
            inst_dest = 16'h0001; // r0
            reg_dest_val = 16'h55AA;
            reg_dest_wr = 1'b1;
            reg_pc_call = 1'b0;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            check_pc_sw(scenario, expected_val, 1'b1);
            reg_dest_wr = 1'b0;
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Additional corner: pc_sw_wr should be 0 when neither condition met
        // (write to non-PC register, no call)
        // --------------------------------------------------------
        begin
            string scenario = "no_pc_write_no_call";
            inst_bw = 1'b0;
            inst_dest = 16'h0002; // r1, not r0
            reg_dest_val = 16'hDEAD;
            reg_dest_wr = 1'b1; // Write to r1
            reg_pc_call = 1'b0;
            // Only check pc_sw_wr is 0; pc_sw value is not checked per spec
            #1;
            if (pc_sw_wr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected 0, got %b",
                       scenario, pc_sw_wr);
            end
            reg_dest_wr = 1'b0;
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Additional corner: pc_sw_wr with reg_pc_call in byte mode
        // --------------------------------------------------------
        begin
            string scenario = "pc_call_byte_mode";
            logic [15:0] expected_val;
            inst_bw = 1'b1;
            inst_dest = 16'h0000;
            reg_dest_val = 16'hBEEF;
            reg_dest_wr = 1'b0;
            reg_pc_call = 1'b1;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            check_pc_sw(scenario, expected_val, 1'b1);
            reg_pc_call = 1'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Additional corner: pc_sw_wr when both reg_dest_wr to r0 and reg_pc_call
        // --------------------------------------------------------
        begin
            string scenario = "pc_write_and_call_simultaneous";
            logic [15:0] expected_val;
            inst_bw = 1'b0;
            inst_dest = 16'h0001; // r0
            reg_dest_val = 16'hCAFE;
            reg_dest_wr = 1'b1;
            reg_pc_call = 1'b1;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            // Both conditions true, pc_sw_wr should still be 1
            check_pc_sw(scenario, expected_val, 1'b1);
            reg_dest_wr = 1'b0;
            reg_pc_call = 1'b0;
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Additional corner: pc_sw_wr deasserted when writing to r0
        // but reg_dest_wr is 0 and reg_pc_call is 0
        // --------------------------------------------------------
        begin
            string scenario = "r0_selected_no_write_no_call";
            inst_bw = 1'b0;
            inst_dest = 16'h0001; // r0 selected
            reg_dest_val = 16'hFFFF;
            reg_dest_wr = 1'b0;
            reg_pc_call = 1'b0;
            #1;
            if (pc_sw_wr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected 0, got %b",
                       scenario, pc_sw_wr);
            end
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // All checks passed
        $display("PASS: [REQ_PC_SWITCH]");
        $finish;
    end

endmodule
