module tb_REQ_PC_SWITCH;
    // DUT signals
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
        .pc_sw_wr       (pc_sw_wr),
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
    always #5 mclk = ~mclk;

    // Expected value tracking
    logic [15:0] expected_pc_sw;
    logic        expected_pc_sw_wr;

    // Helper task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(posedge mclk);
    endtask

    // Helper task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat      <= 4'b0;
        alu_stat_wr   <= 4'b0;
        inst_bw       <= 1'b0;
        inst_dest     <= 16'b0;
        inst_src      <= 16'b0;
        reg_dest_val  <= 16'b0;
        reg_dest_wr   <= 1'b0;
        reg_pc_call   <= 1'b0;
        reg_sp_val    <= 16'b0;
        reg_sp_wr     <= 1'b0;
        reg_sr_wr     <= 1'b0;
        reg_sr_clr    <= 1'b0;
        reg_incr      <= 1'b0;
        pc            <= 16'b0;
    endtask

    // Compute expected reg_dest_val_in based on inst_bw
    function automatic logic [15:0] compute_reg_dest_val_in(
        input logic [15:0] val,
        input logic        bw
    );
        if (bw)
            compute_reg_dest_val_in = {8'b0, val[7:0]};
        else
            compute_reg_dest_val_in = val;
    endfunction

    // Helper task to apply a clock cycle with given inputs
    task automatic apply_cycle(
        input logic [15:0] dest_val,
        input logic [15:0] dest_sel,
        input logic        dest_wr,
        input logic        pc_call,
        input logic        bw,
        input logic [15:0] current_pc
    );
        reg_dest_val  <= dest_val;
        inst_dest     <= dest_sel;
        reg_dest_wr   <= dest_wr;
        reg_pc_call   <= pc_call;
        inst_bw       <= bw;
        pc            <= current_pc;
        @(posedge mclk);
    endtask

    // Check pc_sw and pc_sw_wr against expected values
    task automatic check_pc_switch(
        input string scenario
    );
        @(negedge mclk); // Sample after posedge where outputs settle
        if (pc_sw !== expected_pc_sw) begin
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected 0x%04h, got 0x%04h",
                   scenario, expected_pc_sw, pc_sw);
        end
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b",
                   scenario, expected_pc_sw_wr, pc_sw_wr);
        end
    endtask

    // Test scenario: pc_write_active
    task automatic test_pc_write_active();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // Word mode write to PC (r0)
        scenario_name = "pc_write_active (word mode)";
        test_val = 16'hABCD;
        test_pc  = 16'h1234;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);

        // Another word mode write to PC with different value
        scenario_name = "pc_write_active (word mode, second value)";
        test_val = 16'h55AA;
        test_pc  = 16'hF00D;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: pc_call_active
    task automatic test_pc_call_active();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // CALL instruction: reg_pc_call asserted, dest_wr may be 0
        scenario_name = "pc_call_active (word mode)";
        test_val = 16'hDEAD;
        test_pc  = 16'hBEEF;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0000, 1'b0, 1'b1, 1'b0, test_pc);
        check_pc_switch(scenario_name);

        // CALL with both reg_pc_call and reg_dest_wr asserted
        scenario_name = "pc_call_active (both call and dest_wr)";
        test_val = 16'hCAFE;
        test_pc  = 16'hBABE;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b1, 1'b0, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: pc_write_byte_mode
    task automatic test_pc_write_byte_mode();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // Byte mode write to PC: upper 8 bits should be zeroed
        scenario_name = "pc_write_byte_mode";
        test_val = 16'hABCD;
        test_pc  = 16'h1234;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b1);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b1, test_pc);
        check_pc_switch(scenario_name);

        // Byte mode with different value
        scenario_name = "pc_write_byte_mode (second value)";
        test_val = 16'hFF00;
        test_pc  = 16'hAAAA;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b1);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b1, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: pc_write_word_mode
    task automatic test_pc_write_word_mode();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // Word mode write to PC: full 16 bits passed through
        scenario_name = "pc_write_word_mode";
        test_val = 16'hABCD;
        test_pc  = 16'h1234;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);

        // Word mode with all bits set
        scenario_name = "pc_write_word_mode (all ones)";
        test_val = 16'hFFFF;
        test_pc  = 16'h0000;
        expected_pc_sw    = compute_reg_dest_val_in(test_val, 1'b0);
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: no pc_sw_wr when not writing to PC and no call
    task automatic test_no_pc_switch();
        string scenario_name;

        // Write to non-PC register (r1): pc_sw_wr must be 0
        // pc_sw reflects reg_dest_val_in combinationally, so we only check pc_sw_wr
        scenario_name = "no_pc_switch (write to r1)";
        expected_pc_sw_wr = 1'b0;
        // pc_sw is combinational; we don't check its value here per spec
        apply_cycle(16'hABCD, 16'h0002, 1'b1, 1'b0, 1'b0, 16'h1234);
        @(negedge mclk);
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b",
                   scenario_name, expected_pc_sw_wr, pc_sw_wr);
        end

        // No write at all: pc_sw_wr must be 0
        scenario_name = "no_pc_switch (no write)";
        expected_pc_sw_wr = 1'b0;
        apply_cycle(16'h0000, 16'h0000, 1'b0, 1'b0, 1'b0, 16'h1234);
        @(negedge mclk);
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b",
                   scenario_name, expected_pc_sw_wr, pc_sw_wr);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mclk = 1'b0;
        init_inputs();
        expected_pc_sw    = 16'b0;
        expected_pc_sw_wr = 1'b0;

        // Apply reset
        apply_reset();

        // Run all test scenarios
        test_pc_write_active();
        test_pc_call_active();
        test_pc_write_byte_mode();
        test_pc_write_word_mode();
        test_no_pc_switch();

        // All tests passed
        $display("PASS: [REQ_PC_SWITCH]");
        $finish;
    end

endmodule
