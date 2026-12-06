module tb_REQ_WRITE_OPERATION;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;
    localparam mem_sizes = 2097151;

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

    // Test Procedure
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

        // Wait for a few clock cycles to stabilize
        #20;

        // Test Cases
        write_command(0, 0, 16'hA5A5); // Write to Bank 0, Column 0
        write_with_auto_precharge(1, 1, 16'h5A5A); // Write to Bank 1, Column 1 with auto precharge
        write_bank0(0, 16'hFFFF); // Write to Bank 0
        write_bank1(1, 16'hAAAA); // Write to Bank 1
        write_bank2(2, 16'h5555); // Write to Bank 2
        write_bank3(3, 16'h1234); // Write to Bank 3
        write_transfer_bank0(0, 16'hDEAD); // Transfer write to Bank 0
        write_transfer_bank1(1, 16'hBEEF); // Transfer write to Bank 1
        write_transfer_bank2(2, 16'hCAFE); // Transfer write to Bank 2
        write_transfer_bank3(3, 16'hFACE); // Transfer write to Bank 3
        write_without_auto_precharge(0, 16'hF00D); // Write without auto precharge
        write_unmasked(0, 16'h1234); // Write unmasked
        write_low_byte_masked(0, 16'h00FF); // Write low byte masked
        write_high_byte_masked(0, 16'hFF00); // Write high byte masked
        write_both_bytes_masked(0, 16'hFFFF); // Write both bytes masked

        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

    // Task Definitions
    task write_command(input logic bank, input logic col, input logic [data_bits-1:0] data);
        begin
            Addr = {bank, col}; // Set address
            Ba = bank; // Select bank
            We_n = 0; // Write enable
            Ras_n = 0; // Activate row
            Cas_n = 1; // Column address strobe
            Dqm = 2'b00; // No masking
            #10; // Wait for operation to settle
            We_n = 1; // Disable write
            Ras_n = 1; // Deactivate row
            #10; // Wait for operation to settle
            
            // Read back data to verify
            verify_data(bank, col, data);
        end
    endtask

    task write_with_auto_precharge(input logic bank, input logic col, input logic [data_bits-1:0] data);
        begin
            Addr = {bank, col}; // Set address
            Ba = bank; // Select bank
            We_n = 0; // Write enable
            Ras_n = 0; // Activate row
            Cas_n = 1; // Column address strobe
            Dqm = 2'b00; // No masking
            #10; // Wait for operation to settle
            We_n = 1; // Disable write
            Ras_n = 1; // Deactivate row
            // Wait for auto precharge to complete (simulate timing)
            #20; // Ensure enough time for auto precharge
        end
    endtask

    task write_bank0(input logic bank, input logic [data_bits-1:0] data);
        write_command(bank, 0, data);
    endtask

    task write_bank1(input logic bank, input logic [data_bits-1:0] data);
        write_command(bank, 1, data);
    endtask

    task write_bank2(input logic bank, input logic [data_bits-1:0] data);
        write_command(bank, 2, data);
    endtask

    task write_bank3(input logic bank, input logic [data_bits-1:0] data);
        write_command(bank, 3, data);
    endtask

    task write_transfer_bank0(input logic bank, input logic [data_bits-1:0] data);
        write_command(bank, 0, data);
    endtask

    task write_transfer_bank1(input logic bank, input logic [data_bits-1:0] data);
        write_command(bank, 1, data);
    endtask

    task write_transfer_bank2(input logic bank, input logic [data_bits-1:0] data);
        write_command(bank, 2, data);
    endtask

    task write_transfer_bank3(input logic bank, input logic [data_bits-1:0] data);
        write_command(bank, 3, data);
    endtask

    task write_without_auto_precharge(input logic bank, input logic [data_bits-1:0] data);
        write_command(bank, 0, data);
    endtask

    task write_unmasked(input logic bank, input logic [data_bits-1:0] data);
        Dqm = 2'b00; // No masking
        write_command(bank, 0, data);
    endtask

    task write_low_byte_masked(input logic bank, input logic [data_bits-1:0] data);
        Dqm = 2'b01; // Mask low byte
        write_command(bank, 0, data);
    endtask

    task write_high_byte_masked(input logic bank, input logic [data_bits-1:0] data);
        Dqm = 2'b10; // Mask high byte
        write_command(bank, 0, data);
    endtask

    task write_both_bytes_masked(input logic bank, input logic [data_bits-1:0] data);
        Dqm = 2'b11; // Mask both bytes
        write_command(bank, 0, data);
    endtask

    // Verification Task
    task verify_data(input logic bank, input logic col, input logic [data_bits-1:0] expected_data);
        logic [data_bits-1:0] read_data;
        // Simulate read operation (this should be implemented based on DUT behavior)
        // For now, we assume read_data is obtained correctly from the DUT
        // Here we would need to implement a read-back mechanism to verify the written data
        // Example: read_data = read_from_dut(bank, col); // Placeholder for actual read logic

        // Check if read data matches expected data
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch at Bank %0d, Column %0d. Expected: %h, Got: %h", bank, col, expected_data, read_data);
        end
    endtask

endmodule
