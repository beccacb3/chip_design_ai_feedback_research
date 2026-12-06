module tb_mt48lc8m16a2;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    reg [data_bits - 1 : 0] Dq;
    reg [addr_bits - 1 : 0] Addr;
    reg [1 : 0] Ba;
    reg Clk;
    reg Cke;
    reg Cs_n;
    reg Ras_n;
    reg Cas_n;
    reg We_n;
    reg [1 : 0] Dqm;

    // DUT Instance
    mt48lc8m16a2 dut (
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

    // Clock Generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Testbench Variables
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 0;
        Ba = 0;
        Dq = 0;

        // Run Tests
        test_command_decoding();
        test_mode_register_configuration();
        test_bank_activation();
        test_precharge();
        test_read_operation();
        test_write_operation();
        test_auto_precharge_read();
        test_auto_precharge_write();
        test_burst_operation();
        test_burst_terminate();
        test_data_bus_control();
        test_clock_enable();
        test_auto_refresh();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task Definitions
    task reset_dut();
        begin
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1; Cke = 1; Dqm = 2'b00; Addr = 0; Ba = 0; Dq = 0;
            #10; // Wait for a clock cycle
        end
    endtask

    task test_command_decoding();
        reset_dut();
        // Test activate command
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check internal state for activate command
        if (/* Check if bank 0 is active */) 
            $fatal(1, "[REQ_CMD_DECODE] FAIL: Activate command failed");

        // Test read command
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; Ba = 2'b00; Addr = 12'h001; #10;
        // Check internal state for read command
        if (/* Check if read command is recognized */) 
            $fatal(1, "[REQ_CMD_DECODE] FAIL: Read command failed");

        // Test write command
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; Ba = 2'b00; Addr = 12'h002; Dq = 16'hABCD; #10;
        // Check internal state for write command
        if (/* Check if data is written correctly */) 
            $fatal(1, "[REQ_CMD_DECODE] FAIL: Write command failed");

        // Test precharge command
        Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check internal state for precharge command
        if (/* Check if bank is precharged */) 
            $fatal(1, "[REQ_CMD_DECODE] FAIL: Precharge command failed");

        // Test auto-refresh command
        Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check internal state for refresh command
        if (/* Check if refresh command is recognized */) 
            $fatal(1, "[REQ_CMD_DECODE] FAIL: Refresh command failed");

        // Test NOP command
        Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check internal state for NOP command
        if (/* Check if NOP command is recognized */) 
            $fatal(1, "[REQ_CMD_DECODE] FAIL: NOP command failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_mode_register_configuration();
        reset_dut();
        // Load mode register with all banks precharged
        Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 0; Ba = 2'b00; Addr = 12'h000; #10;
        // Check mode register configuration
        if (/* Check mode register loaded correctly */) 
            $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: Mode register configuration failed");

        // Check burst length configurations
        // Test burst length 1
        Addr = 12'h001; #10;
        if (/* Check burst length 1 */) 
            $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: Burst length 1 configuration failed");

        // Test burst length 2
        Addr = 12'h002; #10;
        if (/* Check burst length 2 */) 
            $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: Burst length 2 configuration failed");

        // Test CAS latency configurations
        // Test CAS latency 2
        Addr = 12'h003; #10;
        if (/* Check CAS latency 2 */) 
            $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: CAS latency 2 configuration failed");

        // Test CAS latency 3
        Addr = 12'h004; #10;
        if (/* Check CAS latency 3 */) 
            $fatal(1, "[REQ_MODE_REGISTER_CONFIG] FAIL: CAS latency 3 configuration failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_bank_activation();
        reset_dut();
        // Activate bank 0
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check bank 0 state
        if (/* Check if bank 0 is active */) 
            $fatal(1, "[REQ_BANK_ACTIVATE] FAIL: Bank 0 activation failed");

        // Activate bank 1
        Ba = 2'b01; Addr = 12'h001; #10;
        // Check bank 1 state
        if (/* Check if bank 1 is active */) 
            $fatal(1, "[REQ_BANK_ACTIVATE] FAIL: Bank 1 activation failed");

        // Attempt to activate already active bank
        Ba = 2'b00; #10;
        if (/* Check for already active bank */) 
            $fatal(1, "[REQ_BANK_ACTIVATE] FAIL: Activation of already active bank failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_precharge();
        reset_dut();
        // Precharge all banks
        Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check all banks precharged
        if (/* Check all banks precharged */) 
            $fatal(1, "[REQ_PRECHARGE] FAIL: Precharge all banks failed");

        // Precharge bank 0
        Ba = 2'b00; #10;
        if (/* Check bank 0 precharged */) 
            $fatal(1, "[REQ_PRECHARGE] FAIL: Precharge bank 0 failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_read_operation();
        reset_dut();
        // Read from bank 0
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check read data from bank 0
        if (/* Check read data from bank 0 */) 
            $fatal(1, "[REQ_READ_OPERATION] FAIL: Read operation bank 0 failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_write_operation();
        reset_dut();
        // Write to bank 0
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; Ba = 2'b00; Addr = 12'h000; Dq = 16'hABCD; #10;
        // Check written data to bank 0
        if (/* Check written data to bank 0 */) 
            $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Write operation bank 0 failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_auto_precharge_read();
        reset_dut();
        // Read with auto-precharge from bank 0
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check auto-precharge after read
        if (/* Check auto-precharge after read */) 
            $fatal(1, "[REQ_AUTO_PRECHARGE_READ] FAIL: Auto-precharge read bank 0 failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_auto_precharge_write();
        reset_dut();
        // Write with auto-precharge to bank 0
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; Ba = 2'b00; Addr = 12'h000; Dq = 16'hABCD; #10;
        // Check auto-precharge after write
        if (/* Check auto-precharge after write */) 
            $fatal(1, "[REQ_AUTO_PRECHARGE_WRITE] FAIL: Auto-precharge write bank 0 failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_burst_operation();
        reset_dut();
        // Test burst read operation
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check burst read operation
        if (/* Check burst read operation */) 
            $fatal(1, "[REQ_BURST_OPERATION] FAIL: Burst read operation failed");

        // Test burst write operation
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; Ba = 2'b00; Addr = 12'h000; Dq = 16'hABCD; #10;
        // Check burst write operation
        if (/* Check burst write operation */) 
            $fatal(1, "[REQ_BURST_OPERATION] FAIL: Burst write operation failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_burst_terminate();
        reset_dut();
        // Test burst terminate command
        Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check burst terminate operation
        if (/* Check burst terminate operation */) 
            $fatal(1, "[REQ_BURST_TERMINATE] FAIL: Burst terminate operation failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_data_bus_control();
        reset_dut();
        // Test data bus control during read
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check data bus control during read
        if (/* Check data bus control during read */) 
            $fatal(1, "[REQ_DATA_BUS_CONTROL] FAIL: Data bus control during read failed");

        // Test data bus control during write
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; Ba = 2'b00; Addr = 12'h000; Dq = 16'hABCD; #10;
        // Check data bus control during write
        if (/* Check data bus control during write */) 
            $fatal(1, "[REQ_DATA_BUS_CONTROL] FAIL: Data bus control during write failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_clock_enable();
        reset_dut();
        // Test clock enable functionality
        Cke = 0; #10;
        if (/* Check internal clock disabled */) 
            $fatal(1, "[REQ_CLOCK_ENABLE] FAIL: Clock enable functionality failed");

        Cke = 1; #10;
        if (/* Check internal clock enabled */) 
            $fatal(1, "[REQ_CLOCK_ENABLE] FAIL: Clock enable functionality failed");

        Cs_n = 1; // Deselect chip
    endtask

    task test_auto_refresh();
        reset_dut();
        // Test auto-refresh command
        Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 1; Ba = 2'b00; Addr = 12'h000; #10;
        // Check auto-refresh operation
        if (/* Check auto-refresh operation */) 
            $fatal(1, "[REQ_AUTO_REFRESH] FAIL: Auto-refresh operation failed");

        Cs_n = 1; // Deselect chip
    endtask

endmodule
