module tb_REQ_READ_DATA_PRELOAD;

    // DUT signals
    logic scl;
    tri sda; // Change to tri for inout compatibility
    
    // Instantiate the DUT
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // Internal signals
    logic [7:0] mem [0:MEM_SIZE-1]; // Internal memory
    logic [7:0] expected_data;       // Expected data for read
    logic [2:0] state;               // Current state of the DUT
    logic [2:0] bit_cnt;             // Bit counter
    logic rw;                        // Read/Write flag

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA line control
    initial begin
        sda = 1'bz; // High impedance
    end

    // Task to drive SDA
    task drive_sda(input logic value);
        begin
            sda = value;
            #5; // Wait for a clock cycle
            sda = 1'bz; // Release the bus
        end
    endtask

    // Task to perform a read operation
    task perform_read(input logic [7:0] mem_address);
        begin
            // Start condition
            drive_sda(0); // SDA goes low
            @(posedge scl); // Wait for SCL to go high
            drive_sda(1); // SDA goes high
            @(posedge scl); // Wait for SCL to go high

            // Send address with R/W bit (1 for read)
            drive_sda({I2C_ADR, 1'b1}); // Send address with read bit
            @(posedge scl); // Wait for SCL to go high

            // Acknowledge from DUT
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Acknowledgment not received after address.");
            end

            // Send memory address
            drive_sda(mem_address);
            @(posedge scl); // Wait for SCL to go high

            // Acknowledge from DUT
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Acknowledgment not received after memory address.");
            end

            // Read data from memory
            @(posedge scl); // Wait for SCL to go high
            expected_data = mem[mem_address]; // Load expected data

            // Check if data is preloaded correctly
            if (sda !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Data not preloaded correctly.");
            end

            // Acknowledge after data read
            drive_sda(0); // Acknowledge
            @(posedge scl); // Wait for SCL to go high
            drive_sda(1); // Release SDA
            @(posedge scl); // Wait for SCL to go high

            // Stop condition
            drive_sda(1); // SDA goes high
            @(posedge scl); // Wait for SCL to go high
            drive_sda(0); // SDA goes low
            @(posedge scl); // Wait for SCL to go high
        end
    endtask

    // Initialize memory and run the test
    initial begin
        // Initialize memory with test data
        mem[0] = 8'hAA; // Address 0
        mem[1] = 8'hBB; // Address 1
        mem[2] = 8'hCC; // Address 2
        mem[3] = 8'hDD; // Address 3

        // Perform read operation on address 1
        perform_read(1);

        // If all checks pass
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        $finish;
    end

endmodule
