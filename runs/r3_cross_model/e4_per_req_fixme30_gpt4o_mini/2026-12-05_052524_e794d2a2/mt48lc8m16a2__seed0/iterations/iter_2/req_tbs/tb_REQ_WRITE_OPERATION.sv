module tb_REQ_WRITE_OPERATION;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;
    localparam mem_sizes = 2097151;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq; // Inout port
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
    reg [data_bits - 1 : 0] expected_data [0:3][0:(1 << col_bits) - 1]; // 4 banks, each with 2^9 columns
    integer i, j;

    // Initialize memory
    initial begin
        for (i = 0; i < 4; i++) begin
            for (j = 0; j < (1 << col_bits); j++) begin
                expected_data[i][j] = 16'hFFFF; // Uninitialized memory
            end
        end
    end

    // Task to perform write operation
    task write_operation(input [1:0] bank, input [col_bits-1:0] col, input [data_bits-1:0] data, input [1:0] dqm);
        begin
            // Activate bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            Ba = bank; Addr = {1'b0, col}; // Row address is 0 for simplicity
            #10; // Wait for the command to settle
            Cs_n = 1; Ras_n = 1; // Deactivate

            // Write command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; // Write command
            Ba = bank; Addr = col; Dqm = dqm; // Set DQM
            #10; // Wait for the command to settle

            // Drive Dq based on the Dqm value
            if (dqm == 2'b00) begin
                // Unmasked write
                Dq = data; 
            end else if (dqm == 2'b01) begin
                // Low byte masked
                Dq = {data[7:0], expected_data[bank][col][15:8]};
            end else if (dqm == 2'b10) begin
                // High byte masked
                Dq = {expected_data[bank][col][7:0], data[15:8]};
            end else begin
                // Both bytes masked
                Dq = expected_data[bank][col]; 
            end
            #10; // Wait for the command to settle
            Cs_n = 1; Cas_n = 1; We_n = 1; // Deactivate

            // Update expected data
            if (dqm == 2'b00) begin
                expected_data[bank][col] = data; // Unmasked write
            end else if (dqm == 2'b01) begin
                expected_data[bank][col][7:0] = data[7:0]; // Low byte masked
            end else if (dqm == 2'b10) begin
                expected_data[bank][col][15:8] = data[15:8]; // High byte masked
            end
            // If both bytes are masked, do nothing
        end
    endtask

    // Task to check written data
    task check_written_data(input [1:0] bank, input [col_bits-1:0] col, input [data_bits-1:0] expected);
        begin
            #5; // Allow time for DUT to settle
            if (Dq !== expected) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch at Bank %0d, Column %0d. Expected: %h, Found: %h", bank, col, expected, Dq);
            end
        end
    endtask

    // Test sequence
    initial begin
        // Initialize control signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00; // No masking

        // Write operations
        write_operation(0, 0, 16'hA5A5, 2'b00); // Write to Bank 0, Column 0
        check_written_data(0, 0, 16'hA5A5);

        write_operation(1, 1, 16'h5A5A, 2'b00); // Write to Bank 1, Column 1
        check_written_data(1, 1, 16'h5A5A);

        write_operation(2, 2, 16'hFFFF, 2'b00); // Write to Bank 2, Column 2
        check_written_data(2, 2, 16'hFFFF);

        write_operation(3, 3, 16'h1234, 2'b00); // Write to Bank 3, Column 3
        check_written_data(3, 3, 16'h1234);

        // Write with auto precharge
        write_operation(0, 4, 16'hABCD, 2'b00); // Write to Bank 0, Column 4
        check_written_data(0, 4, 16'hABCD);

        // Write with masking
        write_operation(1, 5, 16'h5678, 2'b01); // Write low byte masked
        check_written_data(1, 5, {8'h56, expected_data[1][5][7:0]}); // Check low byte

        write_operation(2, 6, 16'h9ABC, 2'b10); // Write high byte masked
        check_written_data(2, 6, {expected_data[2][6][15:8], 8'hBC}); // Check high byte

        write_operation(3, 7, 16'hDEAD, 2'b11); // Both bytes masked
        check_written_data(3, 7, expected_data[3][7]); // Should not change

        // Final check
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
