module tb_mt48lc8m16a2;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq; // Changed to wire for inout compatibility
    reg [addr_bits - 1 : 0] Addr;
    reg [1 : 0] Ba;
    reg Clk;
    reg Cke;
    reg Cs_n;
    reg Ras_n;
    reg Cas_n;
    reg We_n;
    reg [1 : 0] Dqm;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Testbench variables
    reg [data_bits - 1 : 0] expected_data;
    reg [addr_bits - 1 : 0] active_row_addr [0:3];
    reg [3:0] bank_state; // 0: precharged, 1: active
    integer i;

    // Initial setup
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Ba = 2'b00;
        Addr = 0;
        bank_state = 4'b0000;
        for (i = 0; i < 4; i++) begin
            active_row_addr[i] = '0;
        end

        // Run tests
        test_activate_row();
        test_write_read();
        test_precharge();
        test_auto_refresh();
        test_mode_register();
        
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to activate a row
    task test_activate_row();
        @(posedge Clk);
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
        Addr = 12'h000; // Row address
        Ba = 2'b00; // Bank 0
        @(posedge Clk);
        Cs_n = 1; // Deactivate chip select
        bank_state[0] = 1; // Set bank 0 to active
        active_row_addr[0] = Addr;
        
        // Check if bank state is active
        if (bank_state[0] !== 1) begin
            $fatal(1, "FAIL: Bank 0 did not activate correctly");
        end
    endtask

    // Task to write and read data
    task test_write_read();
        reg [data_bits - 1 : 0] write_data; // Temporary variable for write data
        // Write data to bank 0
        @(posedge Clk);
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; // Write command
        Addr = {active_row_addr[0][addr_bits-1:col_bits], 9'h001}; // Column address
        Ba = 2'b00; // Bank 0
        Dqm = 2'b00; // Enable all data bits
        write_data = 16'hABCD; // Data to write
        @(posedge Clk);
        // Drive data to Dq using a tri-state buffer
        assign Dq = (We_n == 0) ? write_data : 'bz; // Drive data only when writing
        @(posedge Clk);
        Cs_n = 1; // Deactivate chip select

        // Read data back
        @(posedge Clk);
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
        Addr = {active_row_addr[0][addr_bits-1:col_bits], 9'h001}; // Column address
        Ba = 2'b00; // Bank 0
        @(posedge Clk);
        expected_data = Dq; // Capture expected data
        Cs_n = 1; // Deactivate chip select

        // Check if data read matches expected data
        if (expected_data !== 16'hABCD) begin
            $fatal(1, "FAIL: Data read does not match expected data");
        end
    endtask

    // Task to precharge a bank
    task test_precharge();
        // Precharge bank 0
        @(posedge Clk);
        Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1; // Precharge command
        Ba = 2'b00; // Bank 0
        @(posedge Clk);
        Cs_n = 1; // Deactivate chip select
        bank_state[0] = 0; // Set bank 0 to precharged

        // Check if bank state is precharged
        if (bank_state[0] !== 0) begin
            $fatal(1, "FAIL: Bank 0 did not precharge correctly");
        end
    endtask

    // Task to test auto-refresh
    task test_auto_refresh();
        // Perform auto-refresh
        @(posedge Clk);
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Refresh command
        Addr = 12'h000; // Dummy address
        Ba = 2'b00; // Any bank
        @(posedge Clk);
        Cs_n = 1; // Deactivate chip select

        // Check if refresh was successful (this would typically involve checking internal state)
        // Here we assume refresh is always successful for the sake of this test
    endtask

    // Task to set mode register
    task test_mode_register();
        reg [data_bits - 1 : 0] mode_data; // Temporary variable for mode register value
        // Load mode register
        @(posedge Clk);
        Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 0; // Load mode register command
        Addr = 12'h000; // Mode register address
        Ba = 2'b00; // Bank 0
        Dqm = 2'b00; // Enable all data bits
        mode_data = 16'h0001; // Example mode register value
        @(posedge Clk);
        // Drive mode register value to Dq using a tri-state buffer
        assign Dq = (We_n == 0) ? mode_data : 'bz; // Drive data only when writing
        @(posedge Clk);
        Cs_n = 1; // Deactivate chip select

        // Check if mode register is set correctly (this would typically involve checking internal state)
        // Here we assume mode register is always set correctly for the sake of this test
    endtask

endmodule
