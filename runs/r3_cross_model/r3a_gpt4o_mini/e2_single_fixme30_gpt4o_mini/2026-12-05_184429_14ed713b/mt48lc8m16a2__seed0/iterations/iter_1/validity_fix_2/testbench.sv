module tb_mt48lc8m16a2;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq; // Change to wire for inout compatibility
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
    reg [data_bits - 1 : 0] mem [0:2**addr_bits-1]; // Memory model
    integer i;

    // Task to initialize memory
    task init_memory;
        begin
            for (i = 0; i < 2**addr_bits; i = i + 1) begin
                mem[i] = 16'hFFFF; // Initialize with a known value
            end
        end
    endtask

    // Task to perform a write operation
    task write_memory(input [addr_bits - 1 : 0] address, input [data_bits - 1 : 0] data);
        begin
            Addr = address;
            Dqm = 2'b00; // No masking
            Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 0; // Write command
            #10; // Wait for a clock cycle
            We_n = 1; // End write command
            mem[address] = data; // Update expected memory
        end
    endtask

    // Task to perform a read operation
    task read_memory(input [addr_bits - 1 : 0] address);
        begin
            Addr = address;
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            #10; // Wait for a clock cycle
            // Wait for access time before checking Dq
            #6; // Wait for tAC (access time)
            if (Dq !== mem[address]) begin
                $fatal(1, "[REQ_READ_OPERATION] FAIL: Read data mismatch at address %0h. Expected: %0h, Got: %0h", address, mem[address], Dq);
            end
        end
    endtask

    // Task to activate a bank
    task activate_bank(input [1:0] bank, input [addr_bits - 1 : 0] row);
        begin
            Ba = bank;
            Addr = row;
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Ras_n = 1; // End activate command
            // Check if bank state is updated (not implemented in this example)
        end
    endtask

    // Task to precharge a bank
    task precharge_bank(input [1:0] bank);
        begin
            Ba = bank;
            Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1; // Precharge command
            #10; // Wait for a clock cycle
            // Check if bank state is updated (not implemented in this example)
        end
    endtask

    // Task to load mode register
    task load_mode_register(input [addr_bits - 1 : 0] mode);
        begin
            Addr = mode;
            Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 0; // Load mode register command
            #10; // Wait for a clock cycle
            We_n = 1; // End load mode register command
            // Check if mode register is loaded correctly (not implemented in this example)
        end
    endtask

    // Test sequence
    initial begin
        Cke = 1; // Enable clock
        Cs_n = 1; // Chip deselected
        Ras_n = 1; // Row address strobe inactive
        Cas_n = 1; // Column address strobe inactive
        We_n = 1; // Write enable inactive
        Dqm = 2'b00; // No masking

        init_memory(); // Initialize memory

        // Test: Activate bank 0
        activate_bank(2'b00, 12'h000); // Activate row 0 in bank 0

        // Test: Write to bank 0
        write_memory(12'h000, 16'h1234); // Write data 0x1234 to address 0

        // Test: Read from bank 0
        read_memory(12'h000); // Read data from address 0

        // Test: Precharge bank 0
        precharge_bank(2'b00); // Precharge bank 0

        // Test: Load mode register
        load_mode_register(12'h001); // Load mode register with address 1

        // Additional tests can be added here...

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
