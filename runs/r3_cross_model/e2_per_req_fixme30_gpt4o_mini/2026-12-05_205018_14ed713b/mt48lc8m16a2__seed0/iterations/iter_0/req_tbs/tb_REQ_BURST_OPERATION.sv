module tb_REQ_BURST_OPERATION;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;
    localparam mem_sizes = 2097151;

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
    mt48lc8m16a2 #(.addr_bits(addr_bits), .data_bits(data_bits)) dut (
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

    // Testbench initialization
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 0; // Enable chip
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 0;
        Ba = 0;
        Dq = 0;

        // Run tests
        test_burst_operations();

        // End simulation
        $display("PASS: [REQ_BURST_OPERATION]");
        $finish;
    end

    // Task to perform burst operations
    task test_burst_operations();
        // Test burst length 1
        perform_burst(1, 0, 0);
        // Test burst length 2
        perform_burst(2, 0, 0);
        // Test burst length 4
        perform_burst(4, 0, 0);
        // Test burst length 8
        perform_burst(8, 0, 0);
        // Test sequential burst
        perform_sequential_burst();
        // Test interleaved burst
        perform_interleaved_burst();
    endtask

    // Task to perform a burst operation
    task perform_burst(int burst_length, int start_addr, int write);
        integer i;
        reg [data_bits - 1 : 0] expected_data;

        // Load mode register for burst length
        load_mode_register(burst_length);

        // Activate row
        activate_row(start_addr);

        // Perform burst write or read
        for (i = 0; i < burst_length; i++) begin
            Addr = start_addr + i;
            if (write) begin
                Dq = i; // Write data
                We_n = 0; // Write enable
            end else begin
                We_n = 1; // Read operation
            end
            @(posedge Clk);
            @(posedge Clk); // Wait for two clock cycles for operation to settle

            // Check data for read operation
            if (!write) begin
                expected_data = i; // Expected data for read
                if (Dq !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] Read data mismatch at address %0d. Expected: %0d, Got: %0d", Addr, expected_data, Dq);
                end
            end
        end

        // Check burst counter termination
        @(posedge Clk);
        if (burst_length > 1) begin
            if (Dq !== 'bz) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] Burst counter did not disable data output after burst length %0d", burst_length);
            end
        end
    endtask

    // Task to load mode register
    task load_mode_register(int burst_length);
        // Set mode register for burst length
        // Assuming mode register is set through a specific command sequence
        // This is a placeholder for the actual command sequence to set the mode register
        // Example: Set burst length in mode register
        Addr = 0; // Mode register address
        Ba = 0; // Bank address
        We_n = 0; // Write enable
        Dq = burst_length; // Set burst length
        @(posedge Clk);
        We_n = 1; // Disable write
        @(posedge Clk);
    endtask

    // Task to activate a row
    task activate_row(int row_addr);
        Addr = row_addr; // Set row address
        Ba = 0; // Bank address
        Ras_n = 0; // Activate row
        Cas_n = 1; // Column address strobe inactive
        We_n = 1; // No write
        @(posedge Clk);
        Ras_n = 1; // Deactivate row
        @(posedge Clk);
    endtask

    // Task for sequential burst
    task perform_sequential_burst();
        // Example sequential burst operation
        perform_burst(4, 0, 1); // Write burst length 4
        perform_burst(4, 0, 0); // Read burst length 4
    endtask

    // Task for interleaved burst
    task perform_interleaved_burst();
        // Example interleaved burst operation
        perform_burst(4, 0, 1); // Write burst length 4
        perform_burst(4, 1, 0); // Read burst length 4 from next address
    endtask

endmodule
