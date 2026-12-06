module tb_REQ_CMD_DECODE;

    // DUT parameters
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

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Internal command state signals from DUT (hierarchical access)
    // These are used to verify command decoding
    wire dut_do_act;
    wire dut_do_read;
    wire dut_do_write;
    wire dut_do_precharge;
    wire dut_do_auto_refresh;
    wire dut_do_load_mode;
    wire dut_do_burst_terminate;
    wire dut_do_nop;

    // Hierarchical references to internal DUT signals
    // Note: Icarus Verilog supports hierarchical access
    assign dut_do_act            = dut.do_act;
    assign dut_do_read           = dut.do_read;
    assign dut_do_write          = dut.do_write;
    assign dut_do_precharge      = dut.do_precharge;
    assign dut_do_auto_refresh   = dut.do_auto_refresh;
    assign dut_do_load_mode      = dut.do_load_mode;
    assign dut_do_burst_terminate = dut.do_burst_terminate;
    assign dut_do_nop            = dut.do_nop;

    // Task to apply a command and check internal signals
    task automatic apply_command(
        input string cmd_name,
        input logic cs_n_val,
        input logic ras_n_val,
        input logic cas_n_val,
        input logic we_n_val,
        input logic exp_act,
        input logic exp_read,
        input logic exp_write,
        input logic exp_precharge,
        input logic exp_auto_refresh,
        input logic exp_load_mode,
        input logic exp_burst_terminate,
        input logic exp_nop
    );
        begin
            // Drive command signals
            Cs_n  <= cs_n_val;
            Ras_n <= ras_n_val;
            Cas_n <= cas_n_val;
            We_n  <= we_n_val;

            // Wait for clock edge
            @(posedge Clk);
            #1; // Small delay to allow combinational logic to settle

            // Check internal command signals
            if (dut_do_act !== exp_act) begin
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: do_act expected %b, got %b",
                       cmd_name, exp_act, dut_do_act);
            end
            if (dut_do_read !== exp_read) begin
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: do_read expected %b, got %b",
                       cmd_name, exp_read, dut_do_read);
            end
            if (dut_do_write !== exp_write) begin
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: do_write expected %b, got %b",
                       cmd_name, exp_write, dut_do_write);
            end
            if (dut_do_precharge !== exp_precharge) begin
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: do_precharge expected %b, got %b",
                       cmd_name, exp_precharge, dut_do_precharge);
            end
            if (dut_do_auto_refresh !== exp_auto_refresh) begin
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: do_auto_refresh expected %b, got %b",
                       cmd_name, exp_auto_refresh, dut_do_auto_refresh);
            end
            if (dut_do_load_mode !== exp_load_mode) begin
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: do_load_mode expected %b, got %b",
                       cmd_name, exp_load_mode, dut_do_load_mode);
            end
            if (dut_do_burst_terminate !== exp_burst_terminate) begin
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: do_burst_terminate expected %b, got %b",
                       cmd_name, exp_burst_terminate, dut_do_burst_terminate);
            end
            if (dut_do_nop !== exp_nop) begin
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: do_nop expected %b, got %b",
                       cmd_name, exp_nop, dut_do_nop);
            end
        end
    endtask

    // Task to initialize the DUT to a known state
    task automatic initialize_dut();
        begin
            // Apply NOP with CKE high for several cycles
            Cs_n  <= 1;
            Ras_n <= 1;
            Cas_n <= 1;
            We_n  <= 1;
            Cke   <= 1;
            Addr  <= 0;
            Ba    <= 0;
            Dqm   <= 0;

            repeat(10) @(posedge Clk);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk   = 0;
        Cke   = 1;
        Cs_n  = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n  = 1;
        Addr  = 0;
        Ba    = 0;
        Dqm   = 0;

        // Wait for initial stabilization
        repeat(5) @(posedge Clk);

        // Initialize DUT
        initialize_dut();

        // Test 1: Activate Command
        // CS_n=0, RAS_n=0, CAS_n=1, WE_n=1
        apply_command("ACTIVATE", 1'b0, 1'b0, 1'b1, 1'b1,
                       1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test 2: Auto Refresh Command
        // CS_n=0, RAS_n=0, CAS_n=0, WE_n=1
        apply_command("AUTO_REFRESH", 1'b0, 1'b0, 1'b0, 1'b1,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0);

        // Test 3: Burst Terminate Command
        // CS_n=0, RAS_n=1, CAS_n=1, WE_n=0
        apply_command("BURST_TERMINATE", 1'b0, 1'b1, 1'b1, 1'b0,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0);

        // Test 4: Load Mode Register Command
        // CS_n=0, RAS_n=0, CAS_n=0, WE_n=0
        apply_command("LOAD_MODE_REGISTER", 1'b0, 1'b0, 1'b0, 1'b0,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0);

        // Test 5: Precharge Command
        // CS_n=0, RAS_n=0, CAS_n=1, WE_n=0
        apply_command("PRECHARGE", 1'b0, 1'b0, 1'b1, 1'b0,
                       1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test 6: Read Command
        // CS_n=0, RAS_n=1, CAS_n=0, WE_n=1
        apply_command("READ", 1'b0, 1'b1, 1'b0, 1'b1,
                       1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test 7: Write Command
        // CS_n=0, RAS_n=1, CAS_n=0, WE_n=0
        apply_command("WRITE", 1'b0, 1'b1, 1'b0, 1'b0,
                       1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // Test 8: NOP Command
        // CS_n=0, RAS_n=1, CAS_n=1, WE_n=1
        apply_command("NOP", 1'b0, 1'b1, 1'b1, 1'b1,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        // Test 9: Chip Deselected (CS_n=1)
        // When CS_n=1, all commands should be NOP
        apply_command("CHIP_DESELECTED_1", 1'b1, 1'b0, 1'b0, 1'b0,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        apply_command("CHIP_DESELECTED_2", 1'b1, 1'b0, 1'b0, 1'b1,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        apply_command("CHIP_DESELECTED_3", 1'b1, 1'b0, 1'b1, 1'b0,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        apply_command("CHIP_DESELECTED_4", 1'b1, 1'b0, 1'b1, 1'b1,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        apply_command("CHIP_DESELECTED_5", 1'b1, 1'b1, 1'b0, 1'b0,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        apply_command("CHIP_DESELECTED_6", 1'b1, 1'b1, 1'b0, 1'b1,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        apply_command("CHIP_DESELECTED_7", 1'b1, 1'b1, 1'b1, 1'b0,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        apply_command("CHIP_DESELECTED_8", 1'b1, 1'b1, 1'b1, 1'b1,
                       1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1);

        // Test 10: Verify that CKE low prevents command execution
        // First, set CKE low
        Cke <= 1'b0;
        @(posedge Clk);
        #1;

        // Apply a valid command (ACTIVATE) while CKE is low
        Cs_n  <= 1'b0;
        Ras_n <= 1'b0;
        Cas_n <= 1'b1;
        We_n  <= 1'b1;
        @(posedge Clk);
        #1;

        // With CKE low, the command should be ignored (NOP)
        if (dut_do_act !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] CKE_LOW: do_act expected 0, got %b", dut_do_act);
        end
        if (dut_do_nop !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] CKE_LOW: do_nop expected 1, got %b", dut_do_nop);
        end

        // Restore CKE high
        Cke <= 1'b1;
        @(posedge Clk);

        // All tests passed
        $display("PASS: [REQ_CMD_DECODE]");
        $finish;
    end

endmodule
