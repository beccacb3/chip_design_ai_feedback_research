// Testbench for REQ_STATUS_REGISTER_UPDATE
// Verifies status register r2 update behavior
module tb_REQ_STATUS_REGISTER_UPDATE;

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
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Expected status register value (tracked independently)
    logic [15:0] expected_r2;

    // Clock generation
    always #5 mclk = ~mclk;

    // Task: Initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat     = 4'b0000;
        alu_stat_wr  = 4'b0000;
        inst_bw      = 1'b0;
        inst_dest    = 16'h0000;
        inst_src     = 16'h0000;
        pc           = 16'h0000;
        puc          = 1'b0;
        reg_dest_val = 16'h0000;
        reg_dest_wr  = 1'b0;
        reg_pc_call  = 1'b0;
        reg_sp_val   = 16'h0000;
        reg_sp_wr    = 1'b0;
        reg_sr_wr    = 1'b0;
        reg_sr_clr   = 1'b0;
        reg_incr     = 1'b0;
    endtask

    // Task: Apply reset (puc pulse)
    task automatic apply_reset();
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        expected_r2 = 16'h0000;
    endtask

    // Task: Wait for a clock cycle and check status output
    task automatic wait_clock_and_check(input string scenario);
        @(posedge mclk);
        #1; // Small delay to allow outputs to settle
        if (status !== expected_r2[3:0]) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s: status mismatch. Expected %b, got %b",
                   scenario, expected_r2[3:0], status);
        end
        // Also verify r2 value through reg_dest when reading r2
        // We can read r2 by setting inst_dest to one-hot for r2 (bit 2)
        inst_dest = 16'h0004; // one-hot for r2
        @(negedge mclk); // Wait for combinational read to settle
        #1;
        if (reg_dest !== expected_r2) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s: reg_dest (r2) mismatch. Expected %h, got %h",
                   scenario, expected_r2, reg_dest);
        end
        inst_dest = 16'h0000;
    endtask

    // Task: Write to r2 via reg_dest_wr with inst_dest selecting r2
    // Ensures alu_stat_wr is cleared to prevent ALU interference
    task automatic write_r2(input [15:0] value);
        // Clear any pending ALU writes to avoid interference
        alu_stat_wr  = 4'b0000;
        alu_stat     = 4'b0000;
        inst_dest    = 16'h0004; // one-hot for r2
        reg_dest_val = value;
        reg_dest_wr  = 1'b1;
        reg_sr_wr    = 1'b1; // r2_wr is derived from reg_sr_wr OR (inst_dest[2] & reg_dest_wr)
        @(posedge mclk);
        reg_dest_wr  = 1'b0;
        reg_sr_wr    = 1'b0;
        inst_dest    = 16'h0000;
        expected_r2  = value;
    endtask

    // Task: Set up ALU status write conditions
    task automatic set_alu_conditions(
        input [3:0] alu_stat_val,
        input [3:0] alu_stat_wr_val
    );
        alu_stat    = alu_stat_val;
        alu_stat_wr = alu_stat_wr_val;
    endtask

    // Task: Apply a clock cycle with no write activity and verify retention
    task automatic clock_retain_check(input string scenario);
        @(posedge mclk);
        #1;
        if (status !== expected_r2[3:0]) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s: status changed unexpectedly. Expected %b, got %b",
                   scenario, expected_r2[3:0], status);
        end
    endtask

    // Main test sequence
    initial begin
        mclk = 1'b0;
        init_inputs();
        apply_reset();

        // Verify reset state
        wait_clock_and_check("reset_state");
        $display("Reset state verified: r2 = %h", expected_r2);

        // =============================================
        // Scenario: sr_clear_active
        // =============================================
        $display("Test: sr_clear_active");
        // First write a known value to r2
        write_r2(16'h00FF);
        wait_clock_and_check("sr_clear_active_pre_write");
        // Now assert reg_sr_clr
        reg_sr_clr = 1'b1;
        @(posedge mclk);
        reg_sr_clr = 1'b0;
        expected_r2 = 16'h0000;
        wait_clock_and_check("sr_clear_active");
        $display("PASSED: sr_clear_active");

        // =============================================
        // Scenario: sr_write_update
        // =============================================
        $display("Test: sr_write_update");
        write_r2(16'h00AB);
        wait_clock_and_check("sr_write_update");
        $display("PASSED: sr_write_update");

        // =============================================
        // Scenario: sr_retain_flags
        // =============================================
        $display("Test: sr_retain_flags");
        // Write a known value to r2
        write_r2(16'h0005); // status = 0101
        wait_clock_and_check("sr_retain_flags_pre");
        // Now perform a clock with no write enables, flags should retain
        clock_retain_check("sr_retain_flags");
        $display("PASSED: sr_retain_flags");

        // =============================================
        // Scenario: alu_flag_0_write_0 (carry flag)
        // =============================================
        $display("Test: alu_flag_0_write_0");
        // Set r2 to all ones first
        write_r2(16'h00FF);
        wait_clock_and_check("alu_flag_0_write_0_pre");
        // Now write 0 to carry flag via ALU
        set_alu_conditions(4'b0000, 4'b0001); // alu_stat[0]=0, alu_stat_wr[0]=1
        @(posedge mclk);
        alu_stat_wr = 4'b0000;
        expected_r2[0] = 1'b0; // carry flag cleared
        wait_clock_and_check("alu_flag_0_write_0");
        $display("PASSED: alu_flag_0_write_0");

        // =============================================
        // Scenario: alu_flag_0_write_1 (carry flag)
        // =============================================
        $display("Test: alu_flag_0_write_1");
        // Set r2 to all zeros first
        write_r2(16'h0000);
        wait_clock_and_check("alu_flag_0_write_1_pre");
        // Now write 1 to carry flag via ALU
        set_alu_conditions(4'b0001, 4'b0001); // alu_stat[0]=1, alu_stat_wr[0]=1
        @(posedge mclk);
        alu_stat_wr = 4'b0000;
        expected_r2[0] = 1'b1; // carry flag set
        wait_clock_and_check("alu_flag_0_write_1");
        $display("PASSED: alu_flag_0_write_1");

        // =============================================
        // Scenario: alu_flag_1_write_0 (zero flag)
        // =============================================
        $display("Test: alu_flag_1_write_0");
        write_r2(16'h00FF);
        wait_clock_and_check("alu_flag_1_write_0_pre");
        set_alu_conditions(4'b0000, 4'b0010); // alu_stat[1]=0, alu_stat_wr[1]=1
        @(posedge mclk);
        alu_stat_wr = 4'b0000;
        expected_r2[1] = 1'b0;
        wait_clock_and_check("alu_flag_1_write_0");
        $display("PASSED: alu_flag_1_write_0");

        // =============================================
        // Scenario: alu_flag_1_write_1 (zero flag)
        // =============================================
        $display("Test: alu_flag_1_write_1");
        write_r2(16'h0000);
        wait_clock_and_check("alu_flag_1_write_1_pre");
        set_alu_conditions(4'b0010, 4'b0010); // alu_stat[1]=1, alu_stat_wr[1]=1
        @(posedge mclk);
        alu_stat_wr = 4'b0000;
        expected_r2[1] = 1'b1;
        wait_clock_and_check("alu_flag_1_write_1");
        $display("PASSED: alu_flag_1_write_1");

        // =============================================
        // Scenario: alu_flag_2_write_0 (negative flag)
        // =============================================
        $display("Test: alu_flag_2_write_0");
        write_r2(16'h00FF);
        wait_clock_and_check("alu_flag_2_write_0_pre");
        set_alu_conditions(4'b0000, 4'b0100); // alu_stat[2]=0, alu_stat_wr[2]=1
        @(posedge mclk);
        alu_stat_wr = 4'b0000;
        expected_r2[2] = 1'b0;
        wait_clock_and_check("alu_flag_2_write_0");
        $display("PASSED: alu_flag_2_write_0");

        // =============================================
        // Scenario: alu_flag_2_write_1 (negative flag)
        // =============================================
        $display("Test: alu_flag_2_write_1");
        write_r2(16'h0000);
        wait_clock_and_check("alu_flag_2_write_1_pre");
        set_alu_conditions(4'b0100, 4'b0100); // alu_stat[2]=1, alu_stat_wr[2]=1
        @(posedge mclk);
        alu_stat_wr = 4'b0000;
        expected_r2[2] = 1'b1;
        wait_clock_and_check("alu_flag_2_write_1");
        $display("PASSED: alu_flag_2_write_1");

        // =============================================
        // Scenario: alu_flag_3_write_0 (overflow flag)
        // =============================================
        $display("Test: alu_flag_3_write_0");
        write_r2(16'h00FF);
        wait_clock_and_check("alu_flag_3_write_0_pre");
        set_alu_conditions(4'b0000, 4'b1000); // alu_stat[3]=0, alu_stat_wr[3]=1
        @(posedge mclk);
        alu_stat_wr = 4'b0000;
        expected_r2[3] = 1'b0;
        wait_clock_and_check("alu_flag_3_write_0");
        $display("PASSED: alu_flag_3_write_0");

        // =============================================
        // Scenario: alu_flag_3_write_1 (overflow flag)
        // =============================================
        $display("Test: alu_flag_3_write_1");
        write_r2(16'h0000);
        wait_clock_and_check("alu_flag_3_write_1_pre");
        set_alu_conditions(4'b1000, 4'b1000); // alu_stat[3]=1, alu_stat_wr[3]=1
        @(posedge mclk);
        alu_stat_wr = 4'b0000;
        expected_r2[3] = 1'b1;
        wait_clock_and_check("alu_flag_3_write_1");
        $display("PASSED: alu_flag_3_write_1");

        // =============================================
        // Scenario: alu_priority_over_sr_write
        // =============================================
        $display("Test: alu_priority_over_sr_write");
        // Set r2 to a known value
        write_r2(16'h0000);
        wait_clock_and_check("alu_priority_over_sr_write_pre");
        // Simultaneously assert ALU write to flags and SR write with different values
        // ALU should take priority for the flags that have alu_stat_wr set
        set_alu_conditions(4'b0101, 4'b1111); // ALU wants to write 0101 to all flags
        // Also try to write different value via reg_dest_wr
        inst_dest    = 16'h0004; // r2
        reg_dest_val = 16'h00FA; // different flags: 1010
        reg_dest_wr  = 1'b1;
        reg_sr_wr    = 1'b1;
        @(posedge mclk);
        alu_stat_wr  = 4'b0000;
        reg_dest_wr  = 1'b0;
        reg_sr_wr    = 1'b0;
        inst_dest    = 16'h0000;
        // ALU flags should take priority for bits [3:0]
        expected_r2[3:0] = 4'b0101;
        // Upper bits [7:4] should come from reg_dest_val since r2_wr is asserted
        expected_r2[7:4] = reg_dest_val[7:4];
        // Upper bits [15:8] should come from reg_dest_val since r2_wr is asserted
        expected_r2[15:8] = reg_dest_val[15:8];
        wait_clock_and_check("alu_priority_over_sr_write");
        $display("PASSED: alu_priority_over_sr_write");

        // =============================================
        // Additional: Test upper bits [7:3] retention
        // =============================================
        $display("Test: upper_bits_retention");
        write_r2(16'h00F0); // Set upper bits to 1111
        wait_clock_and_check("upper_bits_retention_pre");
        // Write only to lower flags via ALU, upper bits should retain
        set_alu_conditions(4'b0000, 4'b0001); // Only write carry flag
        @(posedge mclk);
        alu_stat_wr = 4'b0000;
        expected_r2[0] = 1'b0;
        // Upper bits [7:3] should remain unchanged
        wait_clock_and_check("upper_bits_retention");
        $display("PASSED: upper_bits_retention");

        // =============================================
        // Additional: Test sr_clear overrides everything
        // =============================================
        $display("Test: sr_clear_priority");
        write_r2(16'h00FF);
        wait_clock_and_check("sr_clear_priority_pre");
        // Assert sr_clear along with ALU writes and SR write
        set_alu_conditions(4'b1111, 4'b1111);
        inst_dest    = 16'h0004;
        reg_dest_val = 16'hAAAA;
        reg_dest_wr  = 1'b1;
        reg_sr_wr    = 1'b1;
        reg_sr_clr   = 1'b1;
        @(posedge mclk);
        alu_stat_wr  = 4'b0000;
        reg_dest_wr  = 1'b0;
        reg_sr_wr    = 1'b0;
        reg_sr_clr   = 1'b0;
        inst_dest    = 16'h0000;
        expected_r2  = 16'h0000; // Clear should override everything
        wait_clock_and_check("sr_clear_priority");
        $display("PASSED: sr_clear_priority");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
        $finish;
    end

endmodule
