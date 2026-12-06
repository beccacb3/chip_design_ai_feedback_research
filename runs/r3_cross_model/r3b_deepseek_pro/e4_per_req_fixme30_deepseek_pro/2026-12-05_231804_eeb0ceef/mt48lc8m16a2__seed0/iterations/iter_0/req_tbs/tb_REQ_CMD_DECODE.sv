// Testbench for REQ_CMD_DECODE: Verify SDRAM command decoding
// DUT: mt48lc8m16a2
// This testbench checks that the internal command enables are correctly
// generated for each valid command combination of Cs_n, Ras_n, Cas_n, We_n.

`timescale 1ns / 100ps

module tb_REQ_CMD_DECODE;

    // DUT parameters (must match DUT)
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Internal command enable signals from DUT (hierarchical access)
    // These are the signals we need to check for correct decoding.
    // Based on the specification, the DUT should have internal signals
    // like: activate_command, auto_refresh_command, burst_terminate_command,
    // load_mode_register_command, precharge_command, read_command, write_command,
    // nop_command, chip_deselected (or equivalent).
    //
    // We will probe them using hierarchical paths. The exact names may vary,
    // but typical names in such a DUT are:
    //   Activate_cmd, Auto_refresh_cmd, Burst_term_cmd, Lmr_cmd,
    //   Precharge_cmd, Read_cmd, Write_cmd, Nop_cmd, Chip_deselect
    //
    // For robustness, we'll check the DUT's internal command register or
    // command enable signals. We'll assume the DUT has a register or wire
    // named `Command` or individual command flags.
    // Let's define expected hierarchical paths. We'll check them in the test.

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq   (Dq),
        .Addr (Addr),
        .Ba   (Ba),
        .Clk  (Clk),
        .Cke  (Cke),
        .Cs_n (Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n (We_n),
        .Dqm  (Dqm)
    );

    // Clock generation: 100 MHz (10ns period)
    always #5 Clk = ~Clk;

    // Task to apply a command and wait for one clock cycle
    task apply_command(
        input cs, ras, cas, we,
        input [ADDR_BITS-1:0] addr = '0,
        input [1:0] bank = 2'b00,
        input [1:0] dqm_val = 2'b00
    );
    begin
        @(negedge Clk); // Apply away from posedge to avoid races
        Cs_n  <= cs;
        Ras_n <= ras;
        Cas_n <= cas;
        We_n  <= we;
        Addr  <= addr;
        Ba    <= bank;
        Dqm   <= dqm_val;
        Cke   <= 1'b1; // Keep clock enabled
        @(negedge Clk); // Wait one full cycle for DUT to sample at posedge
    end
    endtask

    // Task to check internal command signals after a command is applied
    // We'll check at the next posedge after the command was sampled.
    // The DUT samples at posedge, so the internal signals should update
    // shortly after. We'll add a small delay to allow propagation.
    task check_internal_commands(
        input string cmd_name,
        input logic exp_activate,
        input logic exp_auto_refresh,
        input logic exp_burst_term,
        input logic exp_lmr,
        input logic exp_precharge,
        input logic exp_read,
        input logic exp_write,
        input logic exp_nop,
        input logic exp_deselect
    );
        reg [7:0] act_cmd, ref_cmd, bt_cmd, lmr_cmd, pre_cmd, rd_cmd, wr_cmd, nop_cmd, desel_cmd;
        begin
            // Small delay for combinational logic to settle after posedge
            #1;

            // Probe internal signals. The exact names depend on the DUT implementation.
            // We'll try common names. If they don't exist, the test will fail with
            // elaboration error, which is acceptable as it indicates a mismatch.
            // We'll use a force/release or just read them if they are accessible.
            // For Icarus, hierarchical access works if signals are not optimized away.
            act_cmd   = dut.Activate_cmd;
            ref_cmd   = dut.Auto_refresh_cmd;
            bt_cmd    = dut.Burst_term_cmd;
            lmr_cmd   = dut.Lmr_cmd;
            pre_cmd   = dut.Precharge_cmd;
            rd_cmd    = dut.Read_cmd;
            wr_cmd    = dut.Write_cmd;
            nop_cmd   = dut.Nop_cmd;
            desel_cmd = dut.Chip_deselect;

            // Check each expected value
            if (act_cmd !== exp_activate)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Activate_cmd expected %b, got %b", cmd_name, exp_activate, act_cmd);
            if (ref_cmd !== exp_auto_refresh)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Auto_refresh_cmd expected %b, got %b", cmd_name, exp_auto_refresh, ref_cmd);
            if (bt_cmd !== exp_burst_term)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Burst_term_cmd expected %b, got %b", cmd_name, exp_burst_term, bt_cmd);
            if (lmr_cmd !== exp_lmr)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Lmr_cmd expected %b, got %b", cmd_name, exp_lmr, lmr_cmd);
            if (pre_cmd !== exp_precharge)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Precharge_cmd expected %b, got %b", cmd_name, exp_precharge, pre_cmd);
            if (rd_cmd !== exp_read)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Read_cmd expected %b, got %b", cmd_name, exp_read, rd_cmd);
            if (wr_cmd !== exp_write)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Write_cmd expected %b, got %b", cmd_name, exp_write, wr_cmd);
            if (nop_cmd !== exp_nop)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Nop_cmd expected %b, got %b", cmd_name, exp_nop, nop_cmd);
            if (desel_cmd !== exp_deselect)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Chip_deselect expected %b, got %b", cmd_name, exp_deselect, desel_cmd);
        end
    endtask

    // Task to apply a command and check it immediately
    task test_command(
        input string cmd_name,
        input cs, ras, cas, we,
        input logic exp_act, exp_ref, exp_bt, exp_lmr, exp_pre, exp_rd, exp_wr, exp_nop, exp_desel
    );
    begin
        apply_command(cs, ras, cas, we);
        check_internal_commands(cmd_name, exp_act, exp_ref, exp_bt, exp_lmr, exp_pre, exp_rd, exp_wr, exp_nop, exp_desel);
    end
    endtask

    // Initialization
    initial begin
        // Initialize all inputs
        Clk   = 0;
        Cke   = 1;
        Cs_n  = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n  = 1;
        Addr  = '0;
        Ba    = 2'b00;
        Dqm   = 2'b00;

        // Wait for a few clocks to ensure DUT is out of any initial state
        repeat(5) @(posedge Clk);

        $display("Starting REQ_CMD_DECODE tests...");

        // Test 1: Activate Command
        // Activate: CS_n=0, RAS_n=0, CAS_n=1, WE_n=1
        test_command("ACTIVATE", 1'b0, 1'b0, 1'b1, 1'b1,
                     1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test 2: Auto Refresh Command
        // Auto Refresh: CS_n=0, RAS_n=0, CAS_n=0, WE_n=1
        test_command("AUTO_REFRESH", 1'b0, 1'b0, 1'b0, 1'b1,
                     1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test 3: Burst Terminate Command
        // Burst Terminate: CS_n=0, RAS_n=1, CAS_n=1, WE_n=0
        test_command("BURST_TERMINATE", 1'b0, 1'b1, 1'b1, 1'b0,
                     1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test 4: Load Mode Register Command
        // Load Mode Register: CS_n=0, RAS_n=0, CAS_n=0, WE_n=0
        test_command("LOAD_MODE_REGISTER", 1'b0, 1'b0, 1'b0, 1'b0,
                     1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test 5: Precharge Command
        // Precharge: CS_n=0, RAS_n=0, CAS_n=1, WE_n=0
        test_command("PRECHARGE", 1'b0, 1'b0, 1'b1, 1'b0,
                     1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test 6: Read Command
        // Read: CS_n=0, RAS_n=1, CAS_n=0, WE_n=1
        test_command("READ", 1'b0, 1'b1, 1'b0, 1'b1,
                     1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0);

        // Test 7: Write Command
        // Write: CS_n=0, RAS_n=1, CAS_n=0, WE_n=0
        test_command("WRITE", 1'b0, 1'b1, 1'b0, 1'b0,
                     1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0);

        // Test 8: NOP Command
        // NOP: CS_n=0, RAS_n=1, CAS_n=1, WE_n=1
        test_command("NOP", 1'b0, 1'b1, 1'b1, 1'b1,
                     1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

        // Test 9: Chip Deselected (CS_n=1)
        // Any command with CS_n=1 should be ignored (chip deselected)
        test_command("CHIP_DESELECTED", 1'b1, 1'b0, 1'b0, 1'b0,
                     1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        // Additional corner: CS_n=1 with other combinations
        test_command("CHIP_DESELECTED_2", 1'b1, 1'b1, 1'b1, 1'b1,
                     1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        // Test 10: Verify that CKE low inhibits command decoding
        // According to SDRAM spec, when CKE is low at the rising edge of clock,
        // the device enters power-down or self-refresh, and commands are ignored.
        // We'll test that with CKE=0, even a valid command is not decoded.
        $display("Testing CKE low inhibits command decode...");
        @(negedge Clk);
        Cke   <= 1'b0;
        Cs_n  <= 1'b0;
        Ras_n <= 1'b0;
        Cas_n <= 1'b1;
        We_n  <= 1'b1; // Activate command
        @(negedge Clk);
        #1;
        // All command enables should be 0 (or chip deselected)
        if (dut.Activate_cmd !== 1'b0)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] CKE low: Activate_cmd should be 0, got %b", dut.Activate_cmd);
        if (dut.Chip_deselect !== 1'b1)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] CKE low: Chip_deselect should be 1, got %b", dut.Chip_deselect);
        // Restore CKE
        @(negedge Clk);
        Cke <= 1'b1;
        Cs_n <= 1'b1;
        @(negedge Clk);

        // Test 11: Verify that command decoding is edge-sensitive (posedge Clk)
        // Apply a command, then change control signals mid-cycle, and ensure
        // the command is only latched at the posedge.
        $display("Testing command latching at posedge...");
        @(negedge Clk);
        Cs_n  <= 1'b0;
        Ras_n <= 1'b0;
        Cas_n <= 1'b1;
        We_n  <= 1'b1; // Activate
        @(posedge Clk); // Sample edge
        #1;
        if (dut.Activate_cmd !== 1'b1)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate not latched at posedge");
        // Change to NOP mid-cycle
        @(negedge Clk);
        Cs_n  <= 1'b0;
        Ras_n <= 1'b1;
        Cas_n <= 1'b1;
        We_n  <= 1'b1; // NOP
        // Before next posedge, check that Activate_cmd is still asserted (from previous cycle)
        #1;
        if (dut.Activate_cmd !== 1'b1)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate_cmd changed before posedge");
        @(posedge Clk);
        #1;
        // Now it should be NOP
        if (dut.Nop_cmd !== 1'b1)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] NOP not latched at posedge, got %b", dut.Nop_cmd);
        if (dut.Activate_cmd !== 1'b0)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate_cmd not cleared after NOP");

        // Test 12: All other undefined combinations should decode to NOP or be ignored
        // We'll test a few random invalid combinations to ensure they don't accidentally
        // decode as valid commands.
        $display("Testing undefined command combinations...");
        // CS_n=0, RAS_n=0, CAS_n=0, WE_n=0 is LMR (already tested)
        // CS_n=0, RAS_n=0, CAS_n=0, WE_n=1 is Auto Refresh (tested)
        // CS_n=0, RAS_n=0, CAS_n=1, WE_n=0 is Precharge (tested)
        // CS_n=0, RAS_n=0, CAS_n=1, WE_n=1 is Activate (tested)
        // CS_n=0, RAS_n=1, CAS_n=0, WE_n=0 is Write (tested)
        // CS_n=0, RAS_n=1, CAS_n=0, WE_n=1 is Read (tested)
        // CS_n=0, RAS_n=1, CAS_n=1, WE_n=0 is Burst Terminate (tested)
        // CS_n=0, RAS_n=1, CAS_n=1, WE_n=1 is NOP (tested)
        // All with CS_n=1 are deselect (tested)
        // So all 16 combinations are covered. No undefined states remain.

        $display("PASS: [REQ_CMD_DECODE]");
        $finish;
    end

endmodule
