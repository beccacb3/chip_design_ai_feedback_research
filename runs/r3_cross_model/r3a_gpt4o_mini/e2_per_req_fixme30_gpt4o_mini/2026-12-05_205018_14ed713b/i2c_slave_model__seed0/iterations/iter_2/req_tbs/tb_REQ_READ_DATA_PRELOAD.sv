module tb_REQ_READ_DATA_PRELOAD;

    // DUT signals
    logic scl;
    logic sda; // SDA will be driven as an inout

    // DUT instance
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal signals
    logic [7:0] expected_data;
    logic [7:0] mem [0:3]; // 4-byte memory

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA control
    task drive_sda(input logic value);
        begin
            // Drive SDA only when it's allowed (during the right clock phase)
            if (scl == 0) begin
                sda = value;
                #1; // Delay to allow for signal stabilization
            end
        end
    endtask

    // Start condition
    task start_condition_task();
        begin
            drive_sda(1); // SDA high
            #1;
            drive_sda(0); // SDA low
            #1;
        end
    endtask

    // Stop condition
    task stop_condition_task();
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

    // Test procedure
    initial begin
        // Initialize memory
        write_memory(0, 8'hAA); // Address 0
        write_memory(1, 8'hBB); // Address 1
        write_memory(2, 8'hCC); // Address 2
        write_memory(3, 8'hDD); // Address 3

        // Start test for read operation
        start_condition_task();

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

        // Wait for the DUT to preload data into mem_do
        #10; // Allow time for DUT to preload data

        // Read data from memory
        expected_data = mem[0]; // Read from address 0

        // Wait for the next SCL cycle to check the data
        #10; // Allow time for the DUT to shift out data

        // Check if the data is shifted out correctly
        if (sda !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Data read from memory does not match expected data.");
        end

        // Stop condition
        stop_condition_task();

        // If all checks pass
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        $finish;
    end

endmodule
