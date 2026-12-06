module tb_REQ_READ_DATA_PRELOAD;

    // DUT signals
    logic scl;
    logic sda;
    
    // DUT instance
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal signals
    logic [7:0] expected_data;
    logic [7:0] mem [0:3]; // 4-byte memory
    logic [2:0] state;
    logic start_condition;
    logic stop_condition;

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA control
    task drive_sda(input logic value);
        begin
            sda = value;
            #1; // Delay to allow for signal stabilization
        end
    endtask

    // Start condition
    task start_condition();
        begin
            drive_sda(1); // SDA high
            #1;
            drive_sda(0); // SDA low
            #1;
        end
    endtask

    // Stop condition
    task stop_condition();
        begin
            drive_sda(0); // SDA low
            #1;
            drive_sda(1); // SDA high
            #1;
        end
    endtask

    // Write memory
    task write_memory(input logic [7:0] address, input logic [7:0] data);
        begin
            mem[address] = data;
        end
    endtask

    // Read memory
    task read_memory(input logic [7:0] address);
        begin
            expected_data = mem[address];
        end
    endtask

    // Test procedure
    initial begin
        // Initialize memory
        write_memory(0, 8'hAA); // Address 0
        write_memory(1, 8'hBB); // Address 1
        write_memory(2, 8'hCC); // Address 2
        write_memory(3, 8'hDD); // Address 3

        // Start test for read operation
        start_condition();

        // Send address (0x20 for read operation)
        drive_sda(7'b0010000); // Address 0x20
        drive_sda(1); // R/W bit (1 for read)
        #10; // Wait for SCL to stabilize

        // Check if the DUT acknowledges the address
        if (sda !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] DUT did not acknowledge address.");
        end

        // Send memory address (0x00)
        drive_sda(8'h00);
        #10; // Wait for SCL to stabilize

        // Check if the DUT acknowledges the memory address
        if (sda !== 0) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] DUT did not acknowledge memory address.");
        end

        // Read data from memory
        read_memory(0); // Read from address 0
        drive_sda(expected_data); // Drive expected data on SDA
        #10; // Wait for SCL to stabilize

        // Check if the data is shifted out correctly
        if (sda !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Data read from memory does not match expected data.");
        end

        // Stop condition
        stop_condition();

        // If all checks pass
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        $finish;
    end

endmodule
