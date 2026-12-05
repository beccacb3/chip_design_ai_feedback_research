module tb_i2c_slave_model;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 16;

    // DUT Signals
    reg scl;
    reg sda;
    wire sda_out;

    // DUT Instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda_out)
    );

    // Internal Signals
    reg [7:0] mem [0:MEM_SIZE-1];
    reg [7:0] expected_data;
    reg [3:0] mem_addr;
    reg [2:0] state;
    reg [2:0] bit_cnt;
    reg rw; // Read/Write flag

    // Clock Generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA Control
    assign sda = (state == 3'b000) ? 1'bz : (state == 3'b001 || state == 3'b100) ? 1'b0 : 1'bz;

    // Test Procedure
    initial begin
        // Initialize memory
        for (int i = 0; i < MEM_SIZE; i++) begin
            mem[i] = 8'hFF; // Initialize with dummy data
        end

        // Initialize SDA
        sda = 1'b1; // Release SDA
        state = 3'b000; // Set initial state to idle
        bit_cnt = 0; // Initialize bit counter
        rw = 0; // Initialize read/write flag

        // Test Cases
        test_start_stop_detection();
        test_address_recognition();
        test_memory_address_reception();
        test_data_storage();
        test_read_data_shift();
        test_sda_output_control();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task Definitions
    task test_start_stop_detection();
        // Start Condition
        sda = 1; #1; // Ensure SDA is high
        scl = 1; #1; // Ensure SCL is high
        sda = 0; #1; // Start condition
        assert (dut.i2c_reset == 1) else $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: Start condition not detected");

        // Stop Condition
        sda = 0; #1; // Ensure SDA is low
        scl = 1; #1; // Ensure SCL is high
        sda = 1; #1; // Stop condition
        assert (dut.i2c_reset == 1) else $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: Stop condition not detected");
    endtask

    task test_address_recognition();
        // Address Match
        sda = 1; #1; // Ensure SDA is high
        for (int i = 0; i < 8; i++) begin
            scl = 0; #1; sda = {I2C_ADR[6-i], sda[7:1]}; // Shift in address
            scl = 1; #1; // Rising edge
        end
        assert (dut.my_adr == 1) else $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: Address match not detected");

        // Address Mismatch
        sda = 1; #1; // Ensure SDA is high
        for (int i = 0; i < 8; i++) begin
            scl = 0; #1; sda = {7'b0000001[6-i], sda[7:1]}; // Shift in a different address
            scl = 1; #1; // Rising edge
        end
        assert (dut.my_adr == 0) else $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: Address mismatch not detected");
    endtask

    task test_memory_address_reception();
        // Write Operation
        rw = 0; // Write
        mem_addr = 8'h05; // Example address
        sda = 1; #1; // Ensure SDA is high
        for (int i = 0; i < 8; i++) begin
            scl = 0; #1; sda = {mem_addr[7-i], sda[7:1]}; // Shift in memory address
            scl = 1; #1; // Rising edge
        end
        assert (dut.mem_adr == mem_addr) else $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: Memory address not received correctly");
    endtask

    task test_data_storage();
        // Write Data
        expected_data = 8'hAA; // Example data
        for (int i = 0; i < 8; i++) begin
            scl = 0; #1; sda = {expected_data[7-i], sda[7:1]}; // Shift in data
            scl = 1; #1; // Rising edge
        end
        assert (mem[mem_addr] == expected_data) else $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Data not stored correctly");
    endtask

    task test_read_data_shift();
        // Read Operation
        rw = 1; // Read
        expected_data = mem[mem_addr]; // Load expected data
        for (int i = 0; i < 8; i++) begin
            scl = 0; #1; // Prepare to shift out
            scl = 1; #1; sda = expected_data[7-i]; // Shift out data
        end
        assert (sda == expected_data) else $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Data not shifted out correctly");
    endtask

    task test_sda_output_control();
        // Check SDA control
        assert (sda === 1'bz) else $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: SDA not released correctly");
        state = 3'b001; // Acknowledge state
        assert (sda === 1'b0) else $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: SDA not driven low correctly");
    endtask

endmodule
