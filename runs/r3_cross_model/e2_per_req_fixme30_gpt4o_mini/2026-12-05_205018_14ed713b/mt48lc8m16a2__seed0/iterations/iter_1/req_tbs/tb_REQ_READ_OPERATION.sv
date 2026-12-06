module tb_REQ_READ_OPERATION;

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

    // Test variables
    reg [data_bits - 1 : 0] expected_data;
    reg [data_bits - 1 : 0] read_data;
    integer i;

    // Task to perform a write operation
    task perform_write(input [addr_bits - 1 : 0] address, input [1:0] bank, input [data_bits - 1 : 0] data);
        begin
            // Activate the bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 0; Ba = bank; Addr = address; Cke = 1;
            #10; // Wait for one clock cycle
            Ras_n = 1; // Deactivate Ras

            // Write data
            Dq = data; // Drive data onto DQ
            Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 0; Ba = bank; Addr = address; 
            #10; // Wait for one clock cycle
            We_n = 1; // Deactivate We
        end
    endtask

    // Task to perform a read operation
    task perform_read(input [addr_bits - 1 : 0] address, input [1:0] bank, input [1:0] dqm_mask);
        begin
            // Activate the bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; Ba = bank; Addr = address; Cke = 1;
            #10; // Wait for one clock cycle
            Ras_n = 1; // Deactivate Ras

            // Issue read command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; Ba = bank; Addr = address; Dqm = dqm_mask;
            #10; // Wait for one clock cycle

            // Read data after access time
            #6; // Wait for tAC
            read_data = Dq; // Sample data from Dq
            if (Dqm == 2'b00) begin // Check if DQM is not masking
                if (read_data !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch at address %h, expected %h, got %h", address, expected_data, read_data);
                end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;

        // Initialize memory with known values
        expected_data = 16'hABCD; // Example data for testing
        Addr = 12'h000; // Address for testing
        Ba = 2'b00; // Bank 0

        // Write data to memory
        perform_write(Addr, Ba, expected_data); // Write expected data to Bank 0

        // Perform read operations
        perform_read(Addr, Ba, 2'b00); // Read without masking
        perform_read(Addr, Ba, 2'b01); // Read with masking on byte lane 0
        perform_read(Addr, Ba, 2'b10); // Read with masking on byte lane 1
        perform_read(Addr, Ba, 2'b11); // Read with masking on both byte lanes

        // Additional read scenarios
        for (i = 0; i < 4; i++) begin
            Ba = i[1:0]; // Change bank
            perform_read(Addr, Ba, 2'b00); // Read from different banks
        end

        // Final check
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
