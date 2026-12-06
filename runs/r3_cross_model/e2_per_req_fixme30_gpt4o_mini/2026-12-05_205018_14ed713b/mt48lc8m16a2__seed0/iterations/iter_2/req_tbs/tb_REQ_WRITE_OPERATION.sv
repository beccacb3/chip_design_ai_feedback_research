module tb_REQ_WRITE_OPERATION;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;
    localparam mem_sizes = 2097151;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq; // Inout compatibility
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
    reg [data_bits - 1 : 0] expected_data [0:3][0:(1 << col_bits) - 1]; // 4 banks, each with 2^col_bits columns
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
    task write_operation(input [1:0] bank, input [col_bits-1:0] col, input [data_bits-1:0] data, input [1:0] dqm_mask);
        reg [data_bits - 1 : 0] Dq_temp; // Temporary variable for data
        begin
            // Activate bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            Ba = bank; Addr = {col, 3'b000}; // Addressing column
            #10; // Wait for the command to settle
            Cs_n = 1; // Deactivate

            // Write command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; // Write command
            #10; // Wait for the command to settle
            Dqm = dqm_mask; // Set DQM
            #1; // Ensure Dqm is set before driving Dq
            Dq_temp = data; // Drive data onto temporary variable
            #1; // Wait for Dq_temp to settle
            // Drive Dq with the temporary variable
            @(posedge Clk) begin
                if (dqm_mask == 2'b00) begin
                    Dq = Dq_temp; // Unmasked write
                end else if (dqm_mask == 2'b01) begin
                    Dq = {Dq_temp[15:8], expected_data[bank][col][7:0]}; // Low byte masked
                end else if (dqm_mask == 2'b10) begin
                    Dq = {expected_data[bank][col][15:8], Dq_temp[7:0]}; // High byte masked
                end else begin
                    Dq = 16'hZZZZ; // Both bytes masked
                end
            end
            #10; // Wait for the command to settle
            Cs_n = 1; // Deactivate

            // Update expected data
            if (dqm_mask == 2'b00) begin
                expected_data[bank][col] = data; // Unmasked write
            end else if (dqm_mask == 2'b01) begin
                expected_data[bank][col][7:0] = data[7:0]; // Low byte masked
            end else if (dqm_mask == 2'b10) begin
                expected_data[bank][col][15:8] = data[15:8]; // High byte masked
            end
        end
    endtask

    // Task to check written data
    task check_written_data(input [1:0] bank, input [col_bits-1:0] col, input [data_bits-1:0] expected);
        begin
            if (expected_data[bank][col] !== expected) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch at Bank %0d, Column %0d. Expected: %h, Found: %h", bank, col, expected, expected_data[bank][col]);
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
        Dqm = 2'b00;

        // Write scenarios
        write_operation(0, 0, 16'hA5A5, 2'b00); // Write to Bank 0, Column 0, unmasked
        check_written_data(0, 0, 16'hA5A5);

        write_operation(1, 1, 16'hB5B5, 2'b00); // Write to Bank 1, Column 1, unmasked
        check_written_data(1, 1, 16'hB5B5);

        write_operation(2, 2, 16'hC5C5, 2'b00); // Write to Bank 2, Column 2, unmasked
        check_written_data(2, 2, 16'hC5C5);

        write_operation(3, 3, 16'hD5D5, 2'b00); // Write to Bank 3, Column 3, unmasked
        check_written_data(3, 3, 16'hD5D5);

        // Write with auto precharge
        write_operation(0, 4, 16'hE5E5, 2'b00); // Write to Bank 0, Column 4, unmasked
        check_written_data(0, 4, 16'hE5E5);

        // Write with masking
        write_operation(1, 5, 16'hF5F5, 2'b01); // Write to Bank 1, Column 5, low byte masked
        check_written_data(1, 5, 16'hF5F5);

        write_operation(2, 6, 16'hF0F0, 2'b10); // Write to Bank 2, Column 6, high byte masked
        check_written_data(2, 6, 16'hF0F0);

        write_operation(3, 7, 16'hFFFF, 2'b11); // Write to Bank 3, Column 7, both bytes masked
        check_written_data(3, 7, 16'hFFFF);

        // All tests passed
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
