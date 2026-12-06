module tb_REQ_DATA_BUS_CONTROL;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq; // Change to wire for bidirectional support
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

        // Test: Read output enabled
        perform_write(0, 0, 2'b00, 16'hABCD); // Write to bank 0, address 0
        perform_precharge(0); // Precharge before read
        perform_read(0, 0, 2'b00, 16'hABCD); // Read from bank 0, address 0
        check_data(16'hABCD, "read_output_enabled");

        // Test: Output disabled driver released
        Dqm = 2'b00; // No masking
        perform_write(0, 0, 2'b00, 16'h1234); // Write to bank 0, address 0
        perform_precharge(0); // Precharge before read
        Dqm = 2'b11; // Mask all
        perform_read(0, 0, 2'b11, 16'hXXXX); // Read from bank 0, address 0
        check_data(16'hXXXX, "output_disabled_driver_released");

        // Test: Read unmasked
        Dqm = 2'b00; // No masking
        perform_write(0, 0, 2'b00, 16'h5678); // Write to bank 0, address 0
        perform_precharge(0); // Precharge before read
        perform_read(0, 0, 2'b00, 16'h5678); // Read from bank 0, address 0
        check_data(16'h5678, "read_unmasked");

        // Test: Read low byte masked
        Dqm = 2'b01; // Mask low byte
        perform_write(0, 0, 2'b00, 16'h9ABC); // Write to bank 0, address 0
        perform_precharge(0); // Precharge before read
        perform_read(0, 0, 2'b01, 16'h9A00); // Read from bank 0, address 0
        check_data(16'h9A00, "read_low_byte_masked");

        // Test: Read high byte masked
        Dqm = 2'b10; // Mask high byte
        perform_write(0, 0, 2'b00, 16'hDEF0); // Write to bank 0, address 0
        perform_precharge(0); // Precharge before read
        perform_read(0, 0, 2'b10, 16'h00F0); // Read from bank 0, address 0
        check_data(16'h00F0, "read_high_byte_masked");

        // Test: Read both bytes masked
        Dqm = 2'b11; // Mask both bytes
        perform_write(0, 0, 2'b00, 16'h1234); // Write to bank 0, address 0
        perform_precharge(0); // Precharge before read
        perform_read(0, 0, 2'b11, 16'h0000); // Read from bank 0, address 0
        check_data(16'h0000, "read_both_bytes_masked");

        // End of tests
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end

    // Task to perform read operation
    task perform_read(input [1:0] bank, input [col_bits-1:0] col_addr, input [1:0] dqm_mask, input [data_bits-1:0] expected_data);
        begin
            // Activate row
            Addr = {bank, 1'b0, 1'b0}; // Example row address
            Ras_n = 0; // Activate
            Cas_n = 1; // Not a column address
            We_n = 1; // Not a write
            @(posedge Clk);
            Ras_n = 1; // Deactivate

            // Read command
            Addr = {bank, col_addr}; // Column address
            Ras_n = 1; // Not a row address
            Cas_n = 0; // Column address strobe
            We_n = 1; // Not a write
            @(posedge Clk);
            Cas_n = 1; // Release column address strobe
            @(posedge Clk); // Wait for data to settle
        end
    endtask

    // Task to perform write operation
    task perform_write(input [1:0] bank, input [col_bits-1:0] col_addr, input [1:0] dqm_mask, input [data_bits-1:0] data);
        begin
            // Activate row
            Addr = {bank, 1'b0, 1'b0}; // Example row address
            Ras_n = 0; // Activate
            Cas_n = 1; // Not a column address
            We_n = 1; // Not a write
            @(posedge Clk);
            Ras_n = 1; // Deactivate

            // Write command
            Addr = {bank, col_addr}; // Column address
            Dqm = dqm_mask; // Data mask
            We_n = 0; // Write enable
            @(posedge Clk);
            We_n = 1; // Release write enable
        end
    endtask

    // Task to perform precharge operation
    task perform_precharge(input [1:0] bank);
        begin
            Addr = {bank, 1'b1, 1'b0}; // Precharge command
            Ras_n = 0; // Activate precharge
            Cas_n = 1; // Not a column address
            We_n = 1; // Not a write
            @(posedge Clk);
            Ras_n = 1; // Deactivate precharge
            @(posedge Clk); // Wait for precharge to complete
        end
    endtask

    // Task to check data
    task check_data(input [data_bits-1:0] expected, input string reason);
        begin
            if (Dq !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Data mismatch on %s: expected %h, got %h", reason, expected, Dq);
            end
        end
    endtask

endmodule
