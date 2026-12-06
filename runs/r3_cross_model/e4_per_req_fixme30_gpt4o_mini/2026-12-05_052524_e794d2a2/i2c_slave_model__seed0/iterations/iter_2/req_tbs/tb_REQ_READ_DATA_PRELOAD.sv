module tb_REQ_READ_DATA_PRELOAD;

    // DUT signals
    logic scl;
    tri sda; // Inout compatibility for DUT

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
    logic sda_drive;                 // Temporary signal to drive SDA

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA line control
    assign sda = (sda_drive) ? 1'b0 : 1'bz; // Drive SDA low or high impedance

    // Task to perform a read operation
    task perform_read(input logic [7:0] mem_address);
        begin
            // Start condition
            sda_drive = 1'b0; // SDA goes low
            @(posedge scl); // Wait for SCL to go high
            sda_drive = 1'b1; // SDA goes high
            @(posedge scl); // Wait for SCL to go high

            // Send address with R/W bit (1 for read)
            sda_drive = {I2C_ADR, 1'b1}; // Send address with read bit
            @(posedge scl); // Wait for SCL to go high

            // Acknowledge from DUT
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Acknowledgment not received after address.");
            end

            // Send memory address
            sda_drive = mem_address; // Send memory address
            @(posedge scl); // Wait for SCL to go high

            // Acknowledge from DUT
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Acknowledgment not received after memory address.");
            end

            // Read data from memory
            @(posedge scl); // Wait for SCL to go high
            expected_data = mem[mem_address]; // Load expected data

            // Check if data is preloaded correctly
            @(posedge scl); // Wait for SCL to go high
            if (sda !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Data not preloaded correctly.");
            end

            // Acknowledge after data read
            sda_drive = 1'b0; // Acknowledge
            @(posedge scl); // Wait for SCL to go high
            sda_drive = 1'b1; // Release SDA
            @(posedge scl); // Wait for SCL to go high

            // Stop condition
            sda_drive = 1'b1; // SDA goes high
            @(posedge scl); // Wait for SCL to go high
            sda_drive = 1'b0; // SDA goes low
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
