module tb_REQ_DATA_BUS_CONTROL;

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

    // Test procedure
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 0; // Enable chip
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00; // No masking
        Addr = 0;
        Ba = 0;

        // Wait for a few clock cycles
        @(posedge Clk);
        @(posedge Clk);

        // Precharge bank before any read operation
        precharge_bank(0);

        // Test: Read output enabled
        perform_read(0, 0, 2'b00, 16'hABCD); // Read from bank 0, address 0
        check_data(16'hABCD, "read_output_enabled");

        // Test: Output disabled, driver released
        Dqm = 2'b00; // No masking
        We_n = 1; // Read operation
        @(posedge Clk);
        Cs_n = 1; // Disable chip
        @(posedge Clk);
        #1; // Wait for a short time to allow DQ to tri-state
        if (Dq !== 16'bz) 
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Output disabled, driver not released");

        // Test: Read unmasked
        Cs_n = 0; // Enable chip
        precharge_bank(0); // Ensure bank is precharged
        perform_read(0, 0, 2'b00, 16'h1234); // Read from bank 0, address 0
        check_data(16'h1234, "read_unmasked");

        // Test: Read low byte masked
        Dqm = 2'b01; // Mask low byte
        precharge_bank(0); // Ensure bank is precharged
        perform_read(0, 0, 2'b01, 16'h5678); // Read from bank 0, address 0
        check_data(16'h5678, "read_low_byte_masked");

        // Test: Read high byte masked
        Dqm = 2'b10; // Mask high byte
        precharge_bank(0); // Ensure bank is precharged
        perform_read(0, 0, 2'b10, 16'h9ABC); // Read from bank 0, address 0
        check_data(16'h9ABC, "read_high_byte_masked");

        // Test: Read both bytes masked
        Dqm = 2'b11; // Mask both bytes
        precharge_bank(0); // Ensure bank is precharged
        perform_read(0, 0, 2'b11, 16'hDEAD); // Read from bank 0, address 0
        check_data(16'hDEAD, "read_both_bytes_masked");

        // End of tests
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end

    // Task to perform read operation
    task perform_read(input [1:0] bank, input [col_bits-1:0] col_addr, input [1:0] dqm_mask, input [data_bits-1:0] expected_data);
        begin
            Ba = bank;
            Addr = {4'b0000, col_addr}; // Assuming row address is 0
            Cs_n = 0; // Enable chip
            Ras_n = 0; // Activate row
            Cas_n = 1; // Column address strobe
            We_n = 1; // Read operation
            @(posedge Clk);
            Ras_n = 1; // Deactivate row
            Cas_n = 0; // Latch column address
            @(posedge Clk);
            Cas_n = 1; // Release column address
            @(posedge Clk);
            Cs_n = 1; // Disable chip
        end
    endtask

    // Task to check data
    task check_data(input [data_bits-1:0] expected, input string reason);
        begin
            @(posedge Clk);
            if (Dq !== expected) 
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Expected %h, got %h for %s", expected, Dq, reason);
        end
    endtask

    // Task to precharge bank
    task precharge_bank(input [1:0] bank);
        begin
            Ba = bank;
            Cs_n = 0; // Enable chip
            Ras_n = 1; // Deactivate row
            Cas_n = 1; // Column address strobe
            We_n = 1; // No operation
            @(posedge Clk);
            Ras_n = 1; // Precharge command
            Cas_n = 1; // Latch column address
            We_n = 1; // No operation
            @(posedge Clk);
            Cs_n = 1; // Disable chip
        end
    endtask

endmodule
